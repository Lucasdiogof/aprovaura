"""Resolução cega v2: concordância sem evidência proporcional não vale."""
import os, sys, unittest
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import run as R

Q = {"id": "x", "materia": "matematica", "dificuldade": "medio", "enunciado": "Um capital de 1200 reais a 5% por 3 meses rende?", "alternativas": ["a", "b", "c", "d"]}
AN = [f"Alternativa {i} analisada em detalhe com o cálculo conferido" for i in range(4)]
BOM = {"id": "x", "resposta": 1, "analise": AN, "evidencia": {"tipo": "calculo", "texto": "J = 1200 * 0,05 * 3 = 180, conferido em Python.", "calculo": "print(1200*0.05*3)"}, "duvidas": []}


class Evid(unittest.TestCase):
    def test_aceita_completo(self): self.assertEqual(R.evidencia_ok(BOM, Q), (True, ""))
    def test_rejeita_sem_analise(self): self.assertFalse(R.evidencia_ok({**BOM, "analise": ["ok"] * 4}, Q)[0])
    def test_rejeita_calculo_ausente(self): self.assertEqual(R.evidencia_ok({**BOM, "evidencia": {**BOM["evidencia"], "calculo": ""}}, Q)[1], "calculo_reproduzivel_ausente")
    def test_dispositivo_exige_citacao(self): self.assertFalse(R.evidencia_ok({**BOM, "evidencia": {"tipo": "dispositivo", "texto": "x" * 50}}, Q)[0])
    def test_duvidas_estruturadas(self):
        self.assertFalse(R.evidencia_ok({**BOM, "duvidas": ["talvez ambígua"]}, Q)[0]); self.assertFalse(R.evidencia_ok({**BOM, "duvidas": None}, Q)[0])
        self.assertTrue(R.evidencia_ok({**BOM, "duvidas": [{"alternativa": 2, "tipo": "ambiguidade", "descricao": "C também pode ser lida como correta"}]}, Q)[0])
    def test_analise_repetida(self): self.assertEqual(R.evidencia_ok({**BOM, "analise": [AN[0]] * 4}, Q)[1], "analise_repetida")


if __name__ == "__main__": unittest.main()
