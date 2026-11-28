"""Invariantes do gerador: 4 alternativas distintas, uma só correta recalculada pelo código, gabarito equilibrado. Rode: python test_gerador.py"""
import random, unittest, gerador as g


class T(unittest.TestCase):
    def test_invariantes_por_familia(self):
        for nome in g.FAMILIAS:
            for seed in range(60):
                q = g.montar(nome, random.Random(seed)); ns = {}
                exec(q["verificacao"]["codigo"], ns)
                self.assertEqual(len(set(q["alternativas"])), 4, nome)
                self.assertEqual([i for i, v in enumerate(ns["valores"]) if abs(v - ns["correta"]) < 1e-9], [q["gabarito"]], nome)
                self.assertGreaterEqual(len(q["explicacao"]), 200, nome)
                self.assertNotRegex(q["explicacao"], r"(?i)alternativa [a-d]\b")

    def test_limite_por_familia_e_equilibrio(self):
        qs = g.gerar("L7", "t", list(g.FAMILIAS), 4, 3)
        self.assertEqual(len(qs), 4 * len(g.FAMILIAS)); self.assertEqual(len({q["enunciado"] for q in qs}), len(qs))
        c = [sum(1 for q in qs if q["gabarito"] == i) for i in range(4)]; self.assertLessEqual(max(c) - min(c), 1)


if __name__ == "__main__": unittest.main()
