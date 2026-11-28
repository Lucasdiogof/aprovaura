import unittest, importar as m


class T(unittest.TestCase):
    def test_nenhuma_fonte_atual_e_importavel(self):
        for fid in m.registro():
            with self.assertRaises(SystemExit): m.pode_importar(fid)

    def test_staging_preserva_5_alternativas(self):
        s = m.para_staging("x", {"alternativas": list("abcde"), "enunciado": "e"}, "L"); self.assertEqual(s["n_alternativas"], 5); self.assertEqual(s["licenca"], "L")


if __name__ == "__main__": unittest.main()
