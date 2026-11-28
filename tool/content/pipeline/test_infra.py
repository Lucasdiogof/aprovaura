"""Regressão: Docker/sandbox indisponível NÃO rejeita questões; bloqueia, preserva e retoma. Rode: python test_infra.py"""
import json, os, sys, unittest
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qc, run
from test_run_cmds import Base, LOTE


class Infra(Base):
    def setUp(self):
        super().setUp(); self.orig = (qc.docker_disponivel, qc._rodar_sandbox, qc.verificar_calculo)

    def tearDown(self): qc.docker_disponivel, qc._rodar_sandbox, qc.verificar_calculo = self.orig; super().tearDown()

    def autoria(self, *qs):
        os.makedirs(os.path.join(self.d, "batches", LOTE, "autoria"), exist_ok=True)
        with open(os.path.join(self.d, "batches", LOTE, "autoria", "gerador_a.jsonl"), "w", encoding="utf-8") as f:
            for q in qs: f.write(json.dumps({k: v for k, v in q.items() if k not in ("estado", "hash", "historico", "motivos", "area")}, ensure_ascii=False) + "\n")

    def test_marcas_de_docker_fora_do_ar_sao_infra(self):
        class R: returncode = 1; stderr = "failed to connect to the docker API at npipe:////./pipe/dockerDesktopLinuxEngine"; stdout = ""
        import subprocess; old = subprocess.run; subprocess.run = lambda *a, **k: R()
        try: rc, _, err = qc._rodar_sandbox("correta=1\nvalores=[1]", 5)
        finally: subprocess.run = old
        self.assertEqual((rc, err), (-1, "sandbox_indisponivel"))
        qc._rodar_sandbox = lambda c, t: (-1, "", "sandbox_indisponivel")
        self.assertEqual(qc.verificar_calculo(self.q("x", "rascunho", verificacao={"tipo": "python", "codigo": "correta=1\nvalores=[1]"}))[0], [qc.INFRA])

    def test_ingest_sem_docker_bloqueia_sem_rejeitar_e_retoma(self):
        a = self.q("L-1", "rascunho"); self.autoria(a); qc.docker_disponivel = lambda *x: False
        run.cmd_ingest(LOTE); r = run.load(LOTE)["L-1"]
        self.assertEqual(r["estado"], "bloqueado_infra"); self.assertFalse(r["motivos"])
        run.cmd_dedupe(LOTE); self.assertEqual(run.load(LOTE)["L-1"]["estado"], "bloqueado_infra")  # dedupe não toca
        self.assertEqual(run.cmd_retomar_infra(LOTE), 0); self.assertEqual(run.load(LOTE)["L-1"]["estado"], "bloqueado_infra")  # ainda fora
        qc.docker_disponivel = lambda *x: True; qc.verificar_calculo = (lambda orig: (lambda q, timeout=30: ([], [])))(qc.verificar_calculo)
        run.cmd_status(LOTE); r = run.load(LOTE)["L-1"]  # retomada automática
        self.assertEqual(r["estado"], "aguardando_revisao"); self.assertEqual(r["historico"][-1]["nota"], "retomada_apos_infra")

    def test_falha_computacional_real_continua_rejeitando(self):
        a = self.q("L-2", "rascunho"); self.autoria(a); qc.docker_disponivel = lambda *x: True
        orig = qc.verificar_calculo; qc.verificar_calculo = lambda q, timeout=30: (["verificacao_diverge:calculo_aponta=[1]_gabarito=0"], [])
        try: run.cmd_ingest(LOTE)
        finally: qc.verificar_calculo = orig
        r = run.load(LOTE)["L-2"]; self.assertEqual(r["estado"], "rejeitada"); self.assertIn("verificacao_diverge", " ".join(r["motivos"]))

    def test_infra_no_meio_do_ingest_nao_rejeita(self):
        a = self.q("L-3", "rascunho"); self.autoria(a); qc.docker_disponivel = lambda *x: True
        orig = qc.verificar_calculo; qc.verificar_calculo = lambda q, timeout=30: ([qc.INFRA], [])
        try: run.cmd_ingest(LOTE)
        finally: qc.verificar_calculo = orig
        self.assertEqual(run.load(LOTE)["L-3"]["estado"], "bloqueado_infra")


if __name__ == "__main__": unittest.main()
