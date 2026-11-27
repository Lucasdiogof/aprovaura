"""Regressão dos comandos reabrir / herdar-resolucao / ingest-fontes do run.py (diretório temporário; sem rede). Rode: python test_run_cmds.py"""
import copy, glob, json, os, shutil, sys, tempfile, unittest
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qc, run
from test_pipeline import BASE

LOTE = "lote-9999"
REAL = qc.CONTENT


class Base(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.mkdtemp(); self.old = (qc.CONTENT, sys.argv)
        os.makedirs(os.path.join(self.d, "curriculum"))
        for f in ("curriculum.json", "sources.json"): shutil.copy(os.path.join(REAL, "curriculum", f), os.path.join(self.d, "curriculum", f))
        qc.CONTENT = self.d; os.makedirs(os.path.join(self.d, "state"), exist_ok=True)

    def tearDown(self): qc.CONTENT, sys.argv = self.old

    def q(self, id, estado, **kw):
        d = copy.deepcopy(BASE); d.update(id=id, estado=estado, area="a", hash=qc.content_hash(d), historico=[{"etapa": "ingest", "estado": estado, "em": "2026-11-27"}], motivos=[]); d.update(kw)
        return d

    def grava(self, *qs): run.save(LOTE, {q["id"]: q for q in qs})
    def le(self): return run.load(LOTE)


class Reabrir(Base):
    def test_reabre_so_estrutural_corrigida_e_preserva_historico(self):
        est = {"historico": [{"etapa": "validacao_estrutural", "estado": "rejeitada", "em": "2026-11-27"}], "motivos": ["validacao_estrutural:topico_desconhecido:x"]}
        ainda = dict(est, topico="matematica_financeira.nao_existe")
        dd = {"historico": [{"etapa": "deduplicacao", "estado": "rejeitada", "em": "2026-11-27"}], "motivos": ["deduplicacao:similaridade"]}
        misto = dict(est, motivos=["validacao_estrutural:x", "deduplicacao:y"])
        self.grava(self.q("ok", "rejeitada", **est), self.q("ainda", "rejeitada", **ainda), self.q("dup", "rejeitada", **dd), self.q("misto", "rejeitada", **misto))
        h0 = self.le()["ok"]["hash"]; run.cmd_reabrir(LOTE); s = self.le()
        self.assertEqual(s["ok"]["estado"], "aguardando_revisao"); self.assertEqual(s["ok"]["hash"], h0)
        self.assertEqual(s["ok"]["motivos"], []); self.assertEqual(s["ok"]["motivos_anteriores"], est["motivos"])
        self.assertEqual(len(s["ok"]["historico"]), 2); self.assertEqual(s["ok"]["historico"][-1]["estado"], "aguardando_revisao")
        for i in ("ainda", "dup", "misto"): self.assertEqual(s[i]["estado"], "rejeitada", i)
        self.assertEqual(len(glob.glob(os.path.join(self.d, "batches", LOTE, "versoes", "*.jsonl"))), 1)  # backup antes de mexer


class Herdar(Base):
    def test_herda_so_se_conteudo_identico_e_original_resolvido(self):
        orig = self.q("o", "em_revisao", resolucao={"resposta": 1}, resolucao_ok=True)
        igual = self.q("r1", "aguardando_revisao", reparo_de="o")
        muda = self.q("r2", "aguardando_revisao", reparo_de="o", alternativas=["a1", "b1", "c1", "d1"])
        gab = self.q("r3", "aguardando_revisao", reparo_de="o", gabarito=2)
        sem = self.q("s", "em_revisao"); r4 = self.q("r4", "aguardando_revisao", reparo_de="s")
        self.grava(orig, igual, muda, gab, sem, r4); run.cmd_herdar_resolucao(LOTE); s = self.le()
        self.assertEqual((s["r1"]["estado"], s["r1"]["resolucao_herdada_de"], s["r1"]["resolucao_ok"]), ("em_revisao", "o", True))
        for i in ("r2", "r3", "r4"): self.assertEqual(s[i]["estado"], "aguardando_revisao", i); self.assertNotIn("resolucao_herdada_de", s[i])


class IngestFontes(Base):
    def _setup(self, materia):
        rej = {"historico": [{"etapa": "verificacao_fontes", "estado": "rejeitada", "em": "2026-11-27"}], "motivos": ["verificacao_fontes:x"], "resolucao_ok": True,
               "revisao": {"parecer": "aprovado", "qualidade_explicacao": 4, "distratores": "bons", "fonte_verificada": None}}
        bom = self.q("bom", "rejeitada", materia=materia, **copy.deepcopy(rej))
        sem_fonte = self.q("semfonte", "rejeitada", materia=materia, **copy.deepcopy(rej))
        ajustar = self.q("ajustar", "rejeitada", materia=materia, **dict(copy.deepcopy(rej), revisao={"parecer": "ajustar", "qualidade_explicacao": 4, "distratores": "bons"}))
        fraco = self.q("fraco", "rejeitada", materia=materia, **dict(copy.deepcopy(rej), revisao={"parecer": "aprovado", "qualidade_explicacao": 2, "distratores": "bons"}))
        sres = self.q("sres", "rejeitada", materia=materia, **dict(copy.deepcopy(rej), resolucao_ok=False))
        outra = self.q("outraetapa", "rejeitada", materia=materia, **dict(copy.deepcopy(rej), historico=[{"etapa": "deduplicacao", "estado": "rejeitada", "em": "x"}]))
        self.grava(bom, sem_fonte, ajustar, fraco, sres, outra)
        p = os.path.join(self.d, "batches", LOTE, "revisao_reforcada"); os.makedirs(p)
        linhas = [{"id": i, "fonte_verificada": True, "nota": "conferido no texto oficial"} for i in ("bom", "ajustar", "fraco", "sres", "outraetapa")] + [{"id": "semfonte", "fonte_verificada": False, "nota": "não abriu"}]
        open(os.path.join(p, "x.jsonl"), "w", encoding="utf-8").write("".join(json.dumps(l) + "\n" for l in linhas))

    def test_proposta_nao_altera_estado(self):
        self._setup("matematica_financeira"); sys.argv = ["run.py", "ingest-fontes", LOTE]; run.cmd_ingest_fontes(LOTE)
        prop = json.load(open(os.path.join(self.d, "state", f"proposta_ingest_fontes_{LOTE}.json"), encoding="utf-8"))
        self.assertEqual([x["id"] for x in prop], ["bom"]); self.assertTrue(all(q["estado"] == "rejeitada" for q in self.le().values()))

    def test_aplicar_publicavel_para_nao_especialista(self):
        self._setup("matematica_financeira"); sys.argv = ["run.py", "ingest-fontes", LOTE, "--aplicar"]; run.cmd_ingest_fontes(LOTE); s = self.le()
        self.assertEqual(s["bom"]["estado"], "publicavel"); self.assertTrue(s["bom"]["revisao"]["fonte_verificada"]); self.assertTrue(s["bom"]["revisao"]["fonte_nota"].startswith("[ingest-fontes]"))
        for i in ("semfonte", "ajustar", "fraco", "sres", "outraetapa"): self.assertEqual(s[i]["estado"], "rejeitada", i)

    def test_aplicar_nunca_pula_revisao_especializada_humana(self):
        m = sorted(qc.ESPECIALISTA)[0]; self.assertIn(m, qc.carregar_curriculo())
        self._setup(m); sys.argv = ["run.py", "ingest-fontes", LOTE, "--aplicar"]; run.cmd_ingest_fontes(LOTE)
        self.assertEqual(self.le()["bom"]["estado"], "revisao_especializada_pendente")


if __name__ == "__main__": unittest.main()
