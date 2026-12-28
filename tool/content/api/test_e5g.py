"""E5g: matriz de tópicos de medicina (leitura autorizada do servidor, versionada em topicos_servidor.json) ligada ao qc, ao ctx e à prontidão. Sem rede, sem banco."""
import json, os, subprocess, sys, unittest

AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
sys.path.insert(0, AQUI); sys.path.insert(0, os.path.join(AQUI, "..", "pipeline"))
import qc, prontidao_lote as P  # noqa: E402
from test_e5c import q  # noqa: E402

ARQ = os.path.join(RAIZ, "tool", "content", "curriculum", "topicos_servidor.json")


class TopicosServidor(unittest.TestCase):
    def test_artefato_sem_segredo_e_so_leitura(self):
        raw = open(ARQ, encoding="utf-8").read(); d = json.loads(raw)
        self.assertEqual(len(d["disciplinas"]["medicina"]["topicos"]), 8)
        for proibido in ("postgres", "password", "eyJ", "secret", "service_role"): self.assertNotIn(proibido, raw)

    def test_qc_aceita_topico_oficial_e_rejeita_inventado(self):
        self.assertEqual(qc.estrutura(q())[0], [])
        self.assertIn("topico_desconhecido:medicina.Cardiologia avançada", qc.estrutura(q(topico="medicina.Cardiologia avançada"))[0])
        self.assertNotIn("topico_nao_conferido:matriz_no_servidor", qc.estrutura(q())[1])

    def test_ctx_mostra_os_topicos(self):
        out = subprocess.run([sys.executable, os.path.join(RAIZ, "tool", "content", "agents", "ctx.py"), "medicina", "--categoria", "enade"], capture_output=True, text=True, encoding="utf-8").stdout
        self.assertIn("Pediatria", out); self.assertIn("matriz completa do servidor", out)

    def test_prontidao_so_falta_o_gasto(self):
        bloq = [n for n, ok, _ in P.avaliar("medicina", "enade") if not ok]
        self.assertEqual(bloq, ["decisão do dono para gastar API neste lote"])


if __name__ == "__main__": unittest.main()
