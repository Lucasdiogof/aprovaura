"""E5f: prontidão offline do lote medicina/ENADE e foto local de tópicos das 38 disciplinas novas. Sem rede, sem banco."""
import json, os, subprocess, sys, unittest

AQUI = os.path.dirname(os.path.abspath(__file__)); CUR = os.path.join(AQUI, "..", "curriculum")
sys.path.insert(0, AQUI)
import prontidao_lote as P  # noqa: E402


class Prontidao(unittest.TestCase):
    def test_medicina_enade_pronto_tecnicamente_so_falta_o_ok_de_gasto(self):
        it = {n: ok for n, ok, _ in P.avaliar("medicina", "enade")}
        for n in ("disciplina e categoria no catálogo", "agentes do lote existem", "qc aceita 4 e 5 alternativas", "orquestrador monta autoria→cega→revisão (dry-run)"):
            self.assertTrue(it[n], n)
        self.assertTrue(it["matriz de tópicos da disciplina em arquivo"])  # E5g: matriz de medicina lida do servidor
        self.assertFalse(it["decisão do dono para gastar API neste lote"])

    def test_disciplina_com_topico_local_passa_na_matriz(self):
        it = {n: ok for n, ok, _ in P.avaliar("farmacia", "concurso")}
        self.assertTrue(it["matriz de tópicos da disciplina em arquivo"])

    def test_prontidao_nao_altera_a_fila_real(self):
        f = os.path.join(AQUI, "orq", "fila.json"); u = os.path.join(AQUI, "orq", "uso.jsonl")
        antes = (open(f, "rb").read(), open(u, "rb").read()); P.avaliar("medicina", "enade")
        self.assertEqual(antes, (open(f, "rb").read(), open(u, "rb").read()))


class TopicosLocais(unittest.TestCase):
    def test_foto_local_bate_com_o_gerador_e_com_o_catalogo(self):
        t = json.load(open(os.path.join(CUR, "topicos_novas_local.json"), encoding="utf-8"))
        novas = {c for c, v in json.load(open(os.path.join(CUR, "disciplinas.json"), encoding="utf-8"))["disciplinas"].items() if v["origem_cuidados"] == "perfil_da_area"}
        self.assertEqual(set(t["disciplinas"]) | set(t["sem_topico_local"]), novas)
        self.assertIn("medicina", t["sem_topico_local"])
        self.assertEqual(sum(map(len, t["disciplinas"].values())), 111)


if __name__ == "__main__": unittest.main()
