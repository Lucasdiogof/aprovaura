#!/usr/bin/env python3
"""Testes (unittest, sem rede/banco) do validador de lotes e do adaptador.  python test_validate_batch.py"""
import glob
import json
import os
import re
import shutil
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import batch_to_seed as bs  # noqa: E402
import validate_batch as vb  # noqa: E402

FX = os.path.join(HERE, "fixtures")
OPC = ["--catalogo", os.path.join(FX, "catalogo_teste.json"), "--existentes", os.path.join(FX, "existentes_fichas_teste.json"),
       "--existentes", os.path.join(FX, "existentes_trilhas_teste.json"), "--existentes", os.path.join(FX, "existentes_flashcards_teste.json"), "--relatorio-dir", "-"]
ESPERADO = json.load(open(os.path.join(FX, "invalidas", "_esperado.json"), encoding="utf-8"))


def _le(f):
    with open(f, "rb") as fh:
        return fh.read()


def roda(entradas, extra=()):
    return vb.executar(vb.parser().parse_args([*entradas, *OPC, *extra]))


class Validas(unittest.TestCase):
    def test_validas_sem_problemas(self):
        for f in sorted(glob.glob(os.path.join(FX, "validas", "*"))):
            with self.subTest(f=os.path.basename(f)):
                self.assertEqual(roda([f]).problemas, [])

    def test_exemplos_recusados_e_permitidos(self):
        for f in sorted(glob.glob(os.path.join(HERE, "exemplos", "*.json*"))):
            with self.subTest(f=os.path.basename(f)):
                self.assertIn("EXEMPLO_SINTETICO", {p["codigo"] for p in roda([f]).problemas})
                self.assertEqual(roda([f], ["--permitir-exemplos"]).problemas, [])

    def test_exemplo_referencia_valida_no_schema(self):
        ref = json.load(open(os.path.join(HERE, "exemplos", "exemplo_referencia.fragmento"), encoding="utf-8"))
        erros = []
        vb.vschema(vb.schemas()["schema_referencia.json"], ref, "$", lambda *a: erros.append(a))
        self.assertEqual(erros, [])

    def test_nao_altera_entrada(self):
        f = os.path.join(FX, "validas", "lote_completo.json")
        antes = _le(f)
        roda([f])
        self.assertEqual(_le(f), antes)

    def test_cli_exit_codes_e_relatorios(self):
        d = tempfile.mkdtemp()
        try:
            ok = vb.main([os.path.join(FX, "validas", "lote_completo.json"), *OPC[:-2], "--relatorio-dir", d])
            self.assertEqual(ok, 0)
            rel = json.load(open(os.path.join(d, "relatorio_validacao.json"), encoding="utf-8"))
            self.assertEqual(rel["erros"], 0)
            self.assertTrue(os.path.exists(os.path.join(d, "relatorio_validacao.md")))
            bad = vb.main([os.path.join(FX, "invalidas", "MOJIBAKE__acentos.json"), *OPC[:-2], "--relatorio-dir", d])
            self.assertEqual(bad, 1)
            p = json.load(open(os.path.join(d, "relatorio_validacao.json"), encoding="utf-8"))["problemas"][0]
            self.assertEqual(set(p), {"arquivo", "registro", "campo", "codigo", "severidade", "motivo"})
        finally:
            shutil.rmtree(d)


class Invalidas(unittest.TestCase):
    def test_cada_invalida_provoca_o_codigo_esperado(self):
        for nome, e in ESPERADO.items():
            with self.subTest(arq=nome):
                ps = roda([os.path.join(FX, "invalidas", nome)]).problemas
                codigos = {p["codigo"] for p in ps}
                erros = {p["codigo"] for p in ps if p["severidade"] == "erro"}
                self.assertIn(e["codigo"], codigos, ps)
                self.assertLessEqual(erros, {e["codigo"], *e["tambem"]}, ps)

    def test_todo_codigo_documentado_tem_fixture_e_vice_versa(self):
        usados = {e["codigo"] for e in ESPERADO.values()}
        self.assertEqual(sorted(set(vb.CODIGOS) - usados), [])
        self.assertEqual(sorted(usados - set(vb.CODIGOS)), [])
        x = {s_[k] for sc in vb.schemas().values() for s_ in _nos(sc) for k in ("x-codigo", "x-codigo-ausente") if k in s_}
        self.assertEqual(sorted(x - set(vb.CODIGOS)), [])

    def test_atualizacao_deliberada_vira_aviso(self):
        ps = roda([os.path.join(FX, "invalidas", "ID_DUPLICADO_EXISTENTE__ficha.json")], ["--permitir-atualizacao"]).problemas
        self.assertEqual([p["severidade"] for p in ps if p["codigo"] == "ID_DUPLICADO_EXISTENTE"], ["aviso"])
        self.assertEqual([p for p in ps if p["severidade"] == "erro"], [])

    def test_duplicidade_entre_arquivos(self):
        a = os.path.join(FX, "validas", "lote_completo.json")
        b = os.path.join(FX, "validas", "lote_completo.jsonl")
        self.assertIn("ID_DUPLICADO_LOTE", {p["codigo"] for p in roda([a, b]).problemas})


def _nos(s):
    yield s
    for v in s.get("properties", {}).values():
        yield from _nos(v)
    if isinstance(s.get("items"), dict):
        yield from _nos(s["items"])


class Adaptador(unittest.TestCase):
    def gera(self, entrada, d):
        rc = bs.main([entrada, *OPC[:-2], "--saida", d])
        self.assertEqual(rc, 0)
        return {n: _le(os.path.join(d, n)) for n in sorted(os.listdir(d))}

    def test_deterministico_e_identico_json_jsonl(self):
        d1, d2, d3 = (tempfile.mkdtemp() for _ in range(3))
        try:
            a = self.gera(os.path.join(FX, "validas", "lote_completo.json"), d1)
            b = self.gera(os.path.join(FX, "validas", "lote_completo.json"), d2)
            c = self.gera(os.path.join(FX, "validas", "lote_completo.jsonl"), d3)
            self.assertEqual(a, b)
            self.assertEqual(a, c)
            self.assertEqual(sorted(a), ["fichas_seed.json", "flashcards_seed.json", "manifest.json", "tracks_extensao_sem_destino.json", "tracks_seed.json", "traducoes_fora_do_lote.json"])
            self.assertNotIn(b"\r", b"".join(a.values()))
        finally:
            for d in (d1, d2, d3):
                shutil.rmtree(d)

    def test_formato_aceito_pelo_importador(self):
        from import_theory import validate  # noqa: PLC0415
        d = tempfile.mkdtemp()
        try:
            s = self.gera(os.path.join(FX, "validas", "lote_completo.json"), d)
            fichas = json.loads(s["fichas_seed.json"])
            self.assertEqual(validate(fichas, False), [])
            self.assertEqual([f["source_id"] for f in fichas], sorted(f["source_id"] for f in fichas))
            self.assertTrue(all(f["published"] is False and f["review_state"] in ("rascunho", "revisada_ia") for f in fichas))
            self.assertEqual(sorted(fichas[1]["translations"]), ["en", "es"])
            self.assertEqual(sorted(fichas[1]["translations"]["en"]), ["body_md", "source_version", "title"])
            tr = json.loads(s["tracks_seed.json"])["tracks"][0]
            self.assertEqual([x["position"] for x in tr["steps"]], [1, 2, 3, 4])
            self.assertEqual(sorted(tr["translations"]["en"]), ["description", "objectives", "steps", "title"])
            self.assertEqual(tr["steps"][0]["sheet_source_ids"], ["N7-matematica-0001"])
            fc = json.loads(s["flashcards_seed.json"])
            self.assertIn("apply_flashcards_to_db", fc["destino_banco"])
            self.assertEqual(len(fc["flashcards"]), 1)
            self.assertNotIn(b"produced_at", b"".join(s.values()))
        finally:
            shutil.rmtree(d)

    def test_recusa_lote_com_erro_e_nao_escreve(self):
        d = os.path.join(tempfile.mkdtemp(), "saida")
        rc = bs.main([os.path.join(FX, "invalidas", "MOJIBAKE__acentos.json"), *OPC[:-2], "--saida", d])
        self.assertEqual(rc, 1)
        self.assertFalse(os.path.exists(d))

    def test_trilha_extensao_e_traducao_fora_do_lote_separadas(self):
        d = tempfile.mkdtemp()
        try:
            src = json.load(open(os.path.join(FX, "validas", "lote_completo.json"), encoding="utf-8"))
            src["records"][[r["record_type"] for r in src["records"]].index("trilha")]["steps"][1]["kind"] = "flashcards"
            src["records"] += [r for r in json.load(open(os.path.join(FX, "invalidas", "TRAD_FONTE_FORA_DO_LOTE__existente.json"), encoding="utf-8"))["records"]
                               if r["record_type"] == "traducao" and r["target_id"].startswith("OLD1")]
            f = os.path.join(d, "lote.json")
            json.dump(src, open(f, "w", encoding="utf-8"), ensure_ascii=False)
            s = self.gera(f, os.path.join(d, "out"))
            self.assertEqual(len(json.loads(s["tracks_seed.json"])["tracks"]), 1)  # flashcards/error_review: o banco aceita (20270112000300)
            self.assertEqual(json.loads(s["tracks_extensao_sem_destino.json"])["tracks"], [])
            self.assertEqual(len(json.loads(s["traducoes_fora_do_lote.json"])["traducoes"]), 2)
        finally:
            shutil.rmtree(d)


class RegraMetaCopiada(unittest.TestCase):
    def test_copia_do_pacote_igual_ao_importador(self):
        import re, import_theory, validate_batch
        fonte = open(validate_batch.__file__, encoding="utf-8").read()
        m = re.search(r"except ImportError:.*?\n\s+META = re\.compile\((r\".*?\"), re\.I\)", fonte, re.S)
        self.assertTrue(m, "copia de META nao encontrada")
        self.assertEqual(eval(m.group(1)), import_theory.META.pattern)

    def test_sem_falso_positivo_em_texto_legitimo(self):
        import import_theory
        for ok in ("Preencha a ficha de cadastro do cliente.", "O dossiê histórico reúne documentos da época.",
                   "Faça um rascunho da redação antes do texto final.", "A revisão humana de conteúdos gerados por IA reduz vieses.",
                   "A ficha técnica do filme inclui o diretor.", "Estude todo o conteúdo antes da prova."):
            self.assertIsNone(import_theory.META.search(ok), ok)
        for ruim in ("Rascunho desta ficha para revisão.", "Fonte a confirmar.", "Revisão humana pendente.", "Conteúdo a conferir.",
                     "Esta ficha ainda não foi revisada.", "Gerado via WebFetch.", "TBD"):
            self.assertIsNotNone(import_theory.META.search(ruim), ruim)


if __name__ == "__main__":
    unittest.main(verbosity=1)
