"""python -m unittest discover -s tool/content/fontes  (preflight de fontes, indexação e trechos)"""
import os, sys, unittest
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fontes as F


class Fontes(unittest.TestCase):
    def test_materia_sem_exigencia_bloqueia(self):
        ok, mot = F.preflight("materia_inexistente"); self.assertFalse(ok); self.assertIn("sem exigência", mot[0])

    def test_documento_nao_coletado_bloqueia(self):
        ok, mot = F.preflight("contabilidade_publica"); self.assertFalse(ok)  # MCASP integral é download manual: tarefa deve ficar bloqueada_fonte

    def test_trechos_artigo(self):
        t = F.trecho("cf88", "art:5"); self.assertTrue(t and t[0]["ref"] == "art 5" and "igual" in t[0]["texto"].lower())

    def test_projeto_de_artigos_nao_e_tratado(self):
        d = F.reg()["rsiwa_cdi"]; self.assertEqual(d["forca"], "projeto_artigos"); self.assertIn("NÃO é tratado", d["obs"])
        self.assertEqual(F.reg()["viena_tratados"]["forca"], "tratado_em_vigor")

    def test_chunking_artigos(self):
        r = F.trechos("preâmbulo\nArt. 1º A\nArt. 2º B\nArt. 3º C\nArt. 4º D\nArt. 5º E\nArt. 6º F", "lei"); self.assertIn("art 6", [x[0] for x in r])


if __name__ == "__main__": unittest.main()
