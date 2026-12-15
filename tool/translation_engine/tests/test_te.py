import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from te import adapters, protect as P, providers as PV, validate as V  # noqa: E402
from te.engine import Engine, load_config  # noqa: E402
from te.export import export  # noqa: E402
from te.store import src_hash  # noqa: E402

DOC = ('## Juros compostos\n\nA fórmula é $M = C(1+i)^t$ e o **montante** cresce.\n\n'
       '- Item um com `codigo()` e https://exemplo.com/x\n- Item dois\n\n'
       '| Taxa | Valor |\n|---|---|\n| mensal | 2% |\n\n$$\\frac{a}{b}=c$$\n\nVeja a alternativa (C).')


def mk(tmp):
    cfg = load_config()
    cfg['db'] = os.path.join(tmp, 't.sqlite')
    return Engine(cfg)


def rec(i='1', f=None, kind='sheet', subject='matematica'):
    return dict(kind=kind, id=i, subject=subject, version=1, fields=f or {'title': 'Juros', 'body_md': DOC})


class T(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.TemporaryDirectory()
        self.e = mk(self.d.name)

    def tearDown(self):
        self.e.store.db.close()
        self.d.cleanup()

    def test_roundtrip_preserva_estrutura(self):
        pr = P.Prot()
        tpl, segs = P.split_doc(DOC, pr)
        back = P.join_doc(tpl, [P.from_wire(P.to_wire(s)) for s in segs], pr)
        self.assertEqual(back, DOC)
        self.assertFalse(any('$' in s or '`' in s for s in segs))

    def test_run_valida_e_usa_tm(self):
        self.e.store.ingest(rec(), ['en', 'es'])
        r = self.e.run(['sheet'], ['en', 'es'], 'mock')
        self.assertEqual((r['done'], r['review'], r['error']), (2, 0, 0), r)
        out = json.loads(self.e.store.q("select fields from items where lang='en'")[0][0])
        self.assertIn('$M = C(1+i)^t$', out['body_md'])
        self.assertIn('(C)', out['body_md'])
        self.assertEqual(V.check('sheet', rec()['fields'], out, 'en')[:0], [])
        self.e.store.ingest(rec('2'), ['en'])  # mesmo texto: tudo vem da memoria
        n = self.e.stats['segs_mt']
        self.e.run(['sheet'], ['en'], 'mock')
        self.assertEqual(self.e.stats['segs_mt'], n)

    def test_titulos_cabecalhos_e_celulas_traduzidos(self):
        self.e.store.ingest(rec(), ['en'])
        self.e.run(['sheet'], ['en'], 'mock')
        row = self.e.store.q('select fields from items')[0][0]
        f = json.loads(row)
        self.assertTrue(f['title'].startswith('[en]'))
        self.assertIn('## [en] Juros compostos', f['body_md'])
        self.assertIn('| [en] Taxa | [en] Valor |', f['body_md'])
        self.assertIn('|---|---|', f['body_md'])
        self.assertEqual(len(f['body_md'].split('\n')), len(DOC.split('\n')))

    def test_texto_em_outro_idioma_nao_e_traduzido(self):
        es = 'Mucha gente cree que el café es malo para la salud. Sin embargo, algunos estudios indican otra cosa.'
        self.e.store.ingest(rec('i', {'prompt': es, 'options': ['Sí', 'No']}, 'question', 'espanhol'), ['en'])
        self.e.run(['question'], ['en'], 'mock')
        self.assertEqual(json.loads(self.e.store.q('select fields from items')[0][0])['prompt'], es)

    def test_questao_gabarito_intacto(self):
        f = {'prompt': 'Quanto vale 2 + 2?', 'options': ['três', 'quatro', 'cinco', 'seis'], 'explanation': 'Porque 2+2=4.'}
        self.e.store.ingest(rec('q', f, 'question'), ['en'])
        self.e.run(['question'], ['en'], 'mock')
        out = json.loads(self.e.store.q('select fields from items')[0][0])
        self.assertEqual(len(out['options']), 4)
        bad = dict(out, options=out['options'][:3])
        self.assertTrue(any('gabarito' in p['msg'] for p in V.check('question', f, bad, 'en')))

    def test_validacao_pega_latex_alterado(self):
        out = {'title': 'x', 'body_md': DOC.replace('(1+i)', '(1+j)')}
        self.assertTrue(any(p['sev'] == 'error' for p in V.check('sheet', rec()['fields'], out, 'en')))

    def test_quota_nunca_estoura(self):
        class Tiny(PV.Mock):
            name = 'azure'
        old = PV.PROVIDERS['azure']
        PV.PROVIDERS['azure'] = Tiny
        try:
            self.e.cfg['providers']['azure'] = {'monthly_limit': 150, 'safety': 1.0}
            for i in range(5):
                self.e.store.ingest(rec(str(i), {'title': 'T%d' % i, 'body_md': 'Texto %d diferente para gastar franquia.' % i}), ['en'])
            r = self.e.run(['sheet'], ['en'], 'azure', workers=1)
            from te.engine import period
            self.assertIn('franquia', r['stopped'])
            self.assertLessEqual(self.e.store.usage('azure', period()), 150)
            self.assertGreater(r['done'], 0)
            self.assertEqual(PV.PROVIDERS['azure'](self.e.cfg['providers']['azure']).monthly_limit(), 150)
            self.assertLessEqual(PV.Azure({'monthly_limit': 10 ** 9}).monthly_limit(), 1_800_000)  # config nao aumenta o gratuito
        finally:
            PV.PROVIDERS['azure'] = old

    def test_retomada_e_export_incremental(self):
        for i in range(4):
            self.e.store.ingest(rec(str(i), {'title': 'T%d' % i, 'body_md': 'Corpo %d.' % i}), ['en'])
        self.e.run(['sheet'], ['en'], 'mock', limit=2)
        self.assertEqual(self.e.store.q("select count(*) from items where status='pending'")[0][0], 2)
        self.e.run(['sheet'], ['en'], 'mock')
        m = export(self.e.store, os.path.join(self.d.name, 'x'), ['sheet'], ['en'])
        self.assertEqual(m['total'], 4)
        sql = open(os.path.join(m['dir'], m['files'][0]['file']), encoding='utf-8').read()
        self.assertIn('on conflict (sheet_id, locale) do nothing', sql)
        self.assertEqual(export(self.e.store, os.path.join(self.d.name, 'x'), ['sheet'], ['en'])['total'], 0)

    def test_traducao_existente_reaproveitada_e_stale(self):
        f = {'prompt': 'Qual a capital?', 'options': ['A', 'B']}
        self.e.store.seed('question', 'q1', 'en', {'prompt': 'What is the capital?', 'options': ['A', 'B']}, 'teste', src_hash(f))
        self.e.store.ingest(rec('q1', f, 'question'), ['en'])
        self.assertEqual(self.e.run(['question'], ['en'], 'mock')['selected'], 0)
        self.e.store.ingest(rec('q1', dict(f, prompt='Outra?'), 'question'), ['en'])
        self.assertEqual(self.e.store.q('select status from items')[0][0], 'stale')

    def test_glossario_aplicado(self):
        f = {'title': 'T', 'body_md': 'O juros compostos e o valor presente importam.'}
        self.e.store.ingest(rec('g', f, subject='matematica_financeira'), ['es'])
        self.e.run(['sheet'], ['es'], 'mock')
        out = json.loads(self.e.store.q('select fields from items')[0][0])
        self.assertIn('interés compuesto', out['body_md'])

    def test_seed_pacote_zip_e_sources(self):
        p = os.path.join(self.d.name, 'f.json')
        json.dump({'records': [{'record_type': 'flashcard', 'id': 'FC-x-1', 'subject': 'x', 'front_md': 'F?', 'back_md': 'B.', 'version': 1}]}, open(p, 'w'))
        self.assertEqual(adapters.sources(p)[0]['fields'], {'front_md': 'F?', 'back_md': 'B.'})


if __name__ == '__main__':
    unittest.main()
