import json
import zipfile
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
    cfg['auto_translate'] = True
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


class GptFlow(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.TemporaryDirectory()
        self.e = mk(self.d.name)
        self.e.cfg['glossaries'] = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'glossaries')
        self.st = self.e.store

    def tearDown(self):
        self.st.db.close()
        self.d.cleanup()

    def lot(self, bid):
        mid = bid.split('-')[0]
        return json.load(open(os.path.join(self.d.name, mid, 'lotes', bid + '.json'), encoding='utf-8'))

    def out(self, bid, bad=None):
        o = {'b': bid, 't': []}
        for t in self.lot(bid)['t']:
            e = {'title': 'T' + t['f']['title'], 'body_md': t['f']['body_md'].replace('Corpo', 'Body')}
            if bad == t['k']:
                e['body_md'] = e['body_md'].replace('x^2', 'x^3')  # formula alterada
            o['t'].append({'k': t['k'], 'en': e, 'es': dict(e)})
        return o

    def test_mega_parcial_zip_resume_fix(self):
        from te import gpt
        st = self.st
        for i in range(5):
            st.ingest(rec('s%d' % i, {'title': 'T%d' % i, 'body_md': 'Corpo %d com $x^2$ e função afim.\n\n- item %d' % (i, i)}), ['en', 'es'])
        r = gpt.pack(st, self.e.cfg, 'sheet', items=100, max_chars=230, out=self.d.name)
        self.assertEqual((r[0]['mega'], r[0]['lotes'], r[0]['itens']), ('MS01', 3, 5))
        with zipfile.ZipFile(r[0]['arquivo']) as z:
            self.assertEqual(sorted(z.namelist()), ['lotes/MS01-01.json', 'lotes/MS01-02.json', 'lotes/MS01-03.json', 'prompt.md'])
            prompt = z.read('prompt.md').decode('utf-8')
        self.assertEqual(prompt.count('função afim ='), 1)  # glossario consolidado, sem repeticao
        self.assertEqual(gpt.pack(st, self.e.cfg, 'sheet', out=self.d.name), [])  # tudo ja esta em lotes abertos
        # sessao do GPT acabou: lote 1 completo (com 1 formula alterada), lote 2 cortado no meio, lote 3 nunca voltou
        full2 = json.dumps(self.out('MS01-02'), separators=(',', ':'))
        zp = os.path.join(self.d.name, 'saidas.zip')
        with zipfile.ZipFile(zp, 'w') as z:
            z.writestr('saida_MS01-01.json', json.dumps(self.out('MS01-01', bad=2)))
            z.writestr('saida_MS01-02.json', full2[:full2.rindex('{"k":2') + 25])
        r = gpt.import_path(st, zp)
        self.assertEqual((r['arquivos'], r['ok'], r['revisar'], r['liberados'], r['truncados']), (2, 4, 2, 2, ['MS01-02']), r)
        self.assertEqual(r['andamento']['MS01'], {'lotes': 3, 'lotes_abertos': 1, 'itens_abertos': 1})
        rz = gpt.resume(st, self.e.cfg, 'MS01', out=self.d.name)
        with zipfile.ZipFile(rz['arquivo']) as z:
            self.assertEqual(sorted(z.namelist()), ['lotes/MS01-03.json', 'prompt.md'])
        again = gpt.pack(st, self.e.cfg, 'sheet', out=self.d.name)  # so o item liberado (ausente do lote cortado)
        self.assertEqual((again[0]['mega'], again[0]['itens']), ('MS02', 1))
        fx = gpt.fixpack(st, self.e.cfg, out=self.d.name)
        ent = json.load(open(os.path.join(self.d.name, fx[0]['lote'], 'entrada.json'), encoding='utf-8'))
        self.assertEqual(sorted(t['l'] for t in ent['t']), ['en', 'es'])
        fixed = {'b': ent['b'], 't': [{'k': t['k'], 'x': t['pt'].replace('Corpo', 'Body')} for t in ent['t']]}
        p2 = os.path.join(self.d.name, 'saida_fix.json')
        json.dump(fixed, open(p2, 'w', encoding='utf-8'))
        self.assertEqual(gpt.import_path(st, p2)['revisar'], 0)

    def test_dedupe_fonte_alterada_e_producao(self):
        from te import gpt
        st = self.st
        st.ingest(rec('a', {'title': 'A', 'body_md': 'Texto a.'}), ['en'])
        st.ingest(rec('b', {'title': 'A', 'body_md': 'Texto a.'}), ['en'])  # fonte identica
        r = gpt.pack(st, self.e.cfg, 'sheet', out=self.d.name)
        self.assertEqual(r[0]['itens'], 1)  # a identica nao e enviada
        st.ingest(rec('a', {'title': 'A', 'body_md': 'Texto a mudou.'}), ['en'])
        p = os.path.join(self.d.name, 'saida_MS01-01.json')
        json.dump({'b': 'MS01-01', 't': [{'k': 1, 'en': {'title': 'A', 'body_md': 'Text a.'}}]}, open(p, 'w'))
        self.assertEqual(gpt.import_path(st, p)['fonte_alterada'], 1)
        st.ingest(rec('c', {'title': 'C', 'body_md': 'Texto c.'}), ['en'])
        self.assertEqual(gpt.reconcile(st, [{'k': 'sheet', 'id': 'c', 'locale': 'en'}])['pendentes_que_ja_estavam_em_producao'], 1)

    def test_piloto_e_export(self):
        from te import gpt
        st = self.st
        for i in range(4):
            st.ingest(rec('s%d' % i, {'title': 'T%d' % i, 'body_md': 'Corpo %d $x^2$.' % i}, subject='matematica'), ['en', 'es'])
        for i in range(4):
            st.ingest(rec('q%d' % i, {'prompt': 'Quanto e %d?' % i, 'options': ['um', 'dois'], 'explanation': 'Porque %d.' % i}, kind='question',
                          subject=('matematica', 'fisica', 'quimica', 'fisica')[i]), ['en', 'es'])
        r = gpt.pilot(st, self.e.cfg, sheets=2, questions=3, out=self.d.name)
        self.assertEqual((r['mega'], r['lotes'], r['itens']), ('MP01', 2, 5))
