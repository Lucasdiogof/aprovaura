"""E5e: traduzir.py (templates) e vies.py (reescrita de alternativas) com 4 ou 5 alternativas e preserve_option_order. Sem rede, sem banco."""
import os, sys, types, unittest

AQUI = os.path.dirname(os.path.abspath(__file__))
C = os.path.join(AQUI, "..")
sys.path.insert(0, C); sys.path.insert(0, os.path.join(C, "pipeline"))
import vies, traduzir as T  # noqa: E402


def alts(n, base=40): return [("x" * base + f" opção distinta número {i}") for i in range(n)]


class Vies(unittest.TestCase):
    def old(self, n, **k): return dict(correct_index=1, options=alts(n, 10), **k)

    def test_4_e_5_alternativas(self):
        for n in (4, 5):
            self.assertEqual(vies.validar(self.old(n), dict(alternativas=alts(n, 10), correct_index=1, racional="r")), [])

    def test_total_tem_que_ser_o_mesmo_e_4_ou_5(self):
        self.assertEqual(vies.validar(self.old(5), dict(alternativas=alts(4), correct_index=1, racional="r")), ["alternativas_invalidas"])
        self.assertEqual(vies.validar(self.old(4), dict(alternativas=alts(5), correct_index=1, racional="r")), ["alternativas_invalidas"])
        self.assertEqual(vies.validar(self.old(5), dict(alternativas=alts(6), correct_index=1, racional="r")), ["alternativas_invalidas"])

    def test_repetidas_com_5(self):
        a = alts(5, 10); a[4] = a[3]
        self.assertIn("alternativas_repetidas", vies.validar(self.old(5), dict(alternativas=a, correct_index=1, racional="r")))

    def test_referencia_posicional_e_ordem_fixa(self):
        a = alts(5, 10); a[4] = "Somente a alternativa E está correta neste caso"
        n = dict(alternativas=a, correct_index=1, racional="r")
        self.assertIn("referencia_posicional", vies.validar(self.old(5), n))
        self.assertNotIn("referencia_posicional", vies.validar(self.old(5, preserve_option_order=True), n))

    def test_merge_req_usa_alternativas_antes(self):  # o old do merge-req só tem correct_index + alternativas_antes
        o = dict(correct_index=0, options=alts(5, 10), preserve_option_order=None)
        self.assertEqual(vies.validar(o, dict(alternativas=alts(5, 10), correct_index=0, racional="r")), [])


def stub_gerador(n, preserve=False):
    q = dict(enunciado="Calcule 12,5 mais 3", alternativas=[str(10 + i) for i in range(n)], gabarito=2, explicacao="Soma 12,5 mais 3 igual a 15,5")
    if preserve: q["preserve_option_order"] = True
    m = types.ModuleType("gerador"); m.montar = lambda f, rng, tipo=0: dict(q); return m


class Traduzir(unittest.TestCase):
    def setUp(self):
        self._g = sys.modules.get("gerador"); self._mem = T.carregar_mem
        sk1, _ = T.esqueleto("Calcule 12,5 mais 3"); sk2, _ = T.esqueleto("Soma 12,5 mais 3 igual a 15,5")
        T.carregar_mem = lambda: {sk1: {"skel": sk1, "en": "Compute ⟦0⟧ plus ⟦1⟧", "es": "Calcule ⟦0⟧ más ⟦1⟧"}, sk2: {"skel": sk2, "en": "Sum ⟦0⟧ plus ⟦1⟧ equals ⟦2⟧", "es": "Suma ⟦0⟧ más ⟦1⟧ igual a ⟦2⟧"}}

    def tearDown(self):
        T.carregar_mem = self._mem
        if self._g is None: sys.modules.pop("gerador", None)
        else: sys.modules["gerador"] = self._g

    def test_trio_4_e_5(self):
        for n in (4, 5):
            sys.modules["gerador"] = stub_gerador(n)
            t = T.trio("fam", 1)
            for loc in ("pt", "en", "es"):
                self.assertEqual(len(t[loc]["alternativas"]), n); self.assertEqual(t[loc]["gabarito"], 2)
            self.assertEqual(t["en"]["enunciado"], "Compute 12.5 plus 3")

    def test_preserve_option_order_acompanha_as_3_linguas(self):
        sys.modules["gerador"] = stub_gerador(5, True)
        t = T.trio("fam", 1)
        self.assertTrue(all(t[l].get("preserve_option_order") for l in ("pt", "en", "es")))
        sys.modules["gerador"] = stub_gerador(5)
        self.assertFalse(any("preserve_option_order" in v for v in T.trio("fam", 1).values()))

    def test_validar_nao_acusa_divergencia_com_5(self):
        sys.modules["gerador"] = stub_gerador(5)
        import io, contextlib
        b = io.StringIO()
        with contextlib.redirect_stdout(b): T.cmd_validar("fam", "3")
        self.assertIn("'divergencias': 0", b.getvalue()); self.assertIn("'itens': 3", b.getvalue())


if __name__ == "__main__": unittest.main()
