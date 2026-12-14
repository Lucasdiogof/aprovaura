"""Origem licenciada_aberta e regra do enunciado curto: python -m unittest discover -s tool/content/pipeline"""
import copy, json, os, sys, unittest
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qc, run
from test_pipeline import BASE, q
from test_run_cmds import Base, LOTE

FL = dict(source_id="openai_mmmlu", source_version="325a01dc", source_locale="pt-BR", source_item_id="anatomy#1",
          license="MIT", attribution="MMMLU © OpenAI; MMLU © Hendrycks et al. MIT", is_official_exam=False)


def lic(**kw):
    return q(origem="licenciada_aberta", fonte_licenciada=copy.deepcopy(FL), **kw)


class Licenciada(unittest.TestCase):
    def test_valida_com_proveniencia(self): self.assertEqual(qc.estrutura(lic())[0], [])

    def test_sem_proveniencia(self):
        e = qc.estrutura(q(origem="licenciada_aberta"))[0]
        self.assertTrue(any(x.startswith("licenciada_sem_proveniencia") for x in e), e)

    def test_marcada_oficial(self):
        d = lic(); d["fonte_licenciada"]["is_official_exam"] = True
        self.assertIn("licenciada_deve_declarar_nao_oficial", qc.estrutura(d)[0])

    def test_idioma_divergente(self):
        d = lic(); d["fonte_licenciada"]["source_locale"] = "en"
        self.assertIn("licenciada_idioma_divergente", qc.estrutura(d)[0])

    def test_banca_continua_proibida(self):
        self.assertIn("cita_banca_ou_instituicao", qc.estrutura(lic(enunciado="(ENEM 2019) " + BASE["enunciado"]))[0])


class EnunciadoCurto(unittest.TestCase):
    def test_curto_vira_aviso_nao_erro(self):
        e, w = qc.estrutura(q(enunciado="O que é um plano de sucessão?"))
        self.assertNotIn("enunciado_curto", e); self.assertIn("enunciado_curto:confirmar_completude_na_revisao", w)

    def test_muito_curto_continua_erro(self): self.assertIn("enunciado_curto", qc.estrutura(q(enunciado="Qual?"))[0])

    def test_normal_sem_aviso(self): self.assertNotIn("enunciado_curto:confirmar_completude_na_revisao", qc.estrutura(q())[1])

    def test_demais_exigencias_mantidas(self):
        e = qc.estrutura(q(enunciado="O que é um plano de sucessão?", explicacao="curta"))[0]
        self.assertIn("explicacao_curta", e)


class RevisaoConfirmaCurto(Base):
    def _revisao(self, **kw):
        p = os.path.join(self.d, "batches", LOTE, "revisao"); os.makedirs(p, exist_ok=True)
        r = dict(id="c", parecer="aprovado", qualidade_explicacao=4, distratores="bons", fonte_verificada=None, motivos=[]); r.update(kw)
        open(os.path.join(p, "a_revisao.jsonl"), "w", encoding="utf-8").write(json.dumps(r) + "\n")

    def _questao(self):
        self.grava(self.q("c", "em_revisao", resolucao_ok=True, avisos=["enunciado_curto:confirmar_completude_na_revisao"]))

    def test_sem_confirmacao_rejeita(self):
        self._questao(); self._revisao(); run.cmd_ingest_review(LOTE)
        s = self.le()["c"]; self.assertEqual(s["estado"], "rejeitada"); self.assertIn("enunciado_curto_sem_confirmacao", str(s["motivos"]))

    def test_com_confirmacao_publica(self):
        self._questao(); self._revisao(enunciado_completo=True); run.cmd_ingest_review(LOTE)
        self.assertEqual(self.le()["c"]["estado"], "publicavel")


class ExportLicenciada(Base):
    def test_export_leva_proveniencia_da_fonte(self):
        self.grava(self.q("l", "publicavel", origem="licenciada_aberta", fonte_licenciada=copy.deepcopy(FL)), self.q("a", "publicavel"))
        run.cmd_export_sql(LOTE)
        sql = open(os.path.join(self.d, "batches", LOTE, "export", f"staging_{LOTE}.sql"), encoding="utf-8").read()
        self.assertEqual(sql.count('"source_item_id": "anatomy#1"'), 1); self.assertIn('"is_official_exam": false', sql)
        self.assertEqual(sql.count('"source_id"'), 1)  # questão autoral não recebe campos de fonte


if __name__ == "__main__":
    unittest.main()
