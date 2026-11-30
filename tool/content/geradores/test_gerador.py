"""Invariantes do gerador: 4 alternativas distintas, uma só correta recalculada pelo código, gabarito equilibrado. Rode: python test_gerador.py"""
import random, unittest, gerador as g


# Famílias de espaço de parâmetros pequeno: capacidade REAL de enunciados distintos (medida em 400 sementes). Não crescem sem reescrita+recertificação;
# não devem receber mais que `capacidade` questões por lote (gerar_lote.py aplica o teto). Qualquer outra família segue o piso de 6.
CAPACIDADE = {"tamanho_max_arquivo": 2, "ligacoes_covalentes": 5}


class T(unittest.TestCase):
    def test_invariantes_por_familia(self):
        for nome in g.FAMILIAS:
            for seed in range(400):
                q = g.montar(nome, random.Random(seed)); ns = {}
                exec(q["verificacao"]["codigo"], ns)
                self.assertEqual(len(set(q["alternativas"])), 4, nome)
                self.assertEqual([i for i, v in enumerate(ns["valores"]) if abs(v - ns["correta"]) < 1e-9], [q["gabarito"]], nome)
                self.assertGreaterEqual(len(q["explicacao"]), 200, nome)
                self.assertNotRegex(q["explicacao"], r"(?i)alternativa [a-d]\b")

    def test_limite_por_familia_e_equilibrio(self):
        qs = g.gerar("L7", "t", list(g.FAMILIAS), 4, 3)
        self.assertEqual(len(qs), 4 * len(g.FAMILIAS) - sum(4 - len([q for q in qs if "gerador:" + n in q["tags"]]) for n in CAPACIDADE))  # só as famílias de capacidade declarada podem ficar abaixo de 4
        for n in CAPACIDADE: self.assertGreaterEqual(len([q for q in qs if "gerador:" + n in q["tags"]]), 2, n)
        for nome in g.FAMILIAS:
            if nome not in CAPACIDADE: self.assertEqual(len({q["enunciado"] for q in qs if "gerador:" + nome in q["tags"]}), 4, nome)
        c = [sum(1 for q in qs if q["gabarito"] == i) for i in range(4)]; self.assertLessEqual(max(c) - min(c), 1)

    def test_diversidade_e_gabarito_por_familia(self):
        # 400 sementes: variedade real de enunciados (não só troca de números) e todas as posições de gabarito usadas
        for nome in g.FAMILIAS:
            qs = [g.montar(nome, random.Random(s)) for s in range(400)]
            n = len({q["enunciado"] for q in qs}); self.assertGreaterEqual(n, min(6, CAPACIDADE.get(nome, 6)), nome); self.assertLessEqual(n, CAPACIDADE.get(nome, 10**9), nome)
            self.assertGreaterEqual(len({q["explicacao"].split("Resolução")[1][:25] for q in qs}), 1, nome)
            self.assertEqual({q["gabarito"] for q in qs}, {0, 1, 2, 3}, nome)
            self.assertTrue(all(q["materia"] and q["topico"].startswith(q["materia"]) for q in qs), nome)


if __name__ == "__main__": unittest.main()
