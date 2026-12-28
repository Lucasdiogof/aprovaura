"""E5i/E6: plano reversível da migração da fila para a E6. Só leitura: nunca grava orq/fila.json. Sem rede, sem banco."""
import json, os, sys, unittest

AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
import migrar_fila_e6 as M  # noqa: E402


def fila():
    """Fila ORIGINAL (esp-*): a real já foi migrada na E6, então desfaz a migração em memória."""
    with open(M.FILA, encoding="utf-8") as f: return M.reverter(json.load(f)["tarefas"])


class PlanoFilaE6(unittest.TestCase):
    def test_309_tarefas_82_agentes_e_nenhuma_em_andamento(self):
        pl = M.plano(fila())
        self.assertEqual(len(pl), 309); self.assertEqual(len({p["agente_original"] for p in pl}), 82)
        self.assertTrue(all(p["disciplina_no_catalogo"] for p in pl)); self.assertTrue(all(p["estado"] in ("concluida", "sem_itens_elegiveis") for p in pl))

    def test_ida_e_volta_devolve_a_fila_identica(self):
        ts = fila(); pl = M.plano(ts); novo = M.aplicar(ts, pl)
        self.assertEqual(sum(1 for t in novo if t["agente"] == M.NOVO and "agente_legado" in t), 309)
        self.assertFalse(any(str(t.get("agente") or "").startswith("esp-") for t in novo))
        self.assertEqual(json.dumps(M.reverter(novo), sort_keys=True), json.dumps(ts, sort_keys=True))

    def test_fila_real_esta_migrada_na_e6(self):
        with open(M.FILA, encoding="utf-8") as f: real = json.load(f)["tarefas"]
        self.assertFalse(any(M.e_legado(t) for t in real)); self.assertEqual(sum("agente_legado" in t for t in real), 309)
        self.assertEqual(json.dumps(M.aplicar(fila(), M.plano(fila())), sort_keys=True), json.dumps(real, sort_keys=True))

    def test_nao_altera_a_lista_de_entrada_nem_o_arquivo(self):
        antes = open(M.FILA, "rb").read(); ts = fila(); copia = json.dumps(ts, sort_keys=True)
        M.aplicar(ts, M.plano(ts)); M.main([])
        self.assertEqual(json.dumps(ts, sort_keys=True), copia); self.assertEqual(open(M.FILA, "rb").read(), antes)

    def test_categoria_so_quando_unica(self):
        for p in M.plano(fila()):
            cs = M._catalogo()[p["materia"]]["categorias"]
            self.assertEqual(p["categoria_sugerida"], cs[0] if len(cs) == 1 else None)

    def test_plano_gravado_confere_com_o_calculado(self):
        with open(os.path.join(AQUI, "..", "..", "..", "docs", "content", "agentes", "PLANO_E6_FILA.json"), encoding="utf-8") as f: gravado = json.load(f)["tarefas"]
        self.assertEqual(gravado, M.plano(fila()))



if __name__ == "__main__": unittest.main()
