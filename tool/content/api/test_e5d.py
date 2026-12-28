"""E5d: métricas, viés, qualidade e controles com 4 ou 5 alternativas; impacto das 38 disciplinas nos conjuntos NORMATIVAS/ESPECIALISTA/MUTAVEIS. Sem rede, sem banco."""
import os, random, sys, unittest

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "..", "pipeline"))
import qc, gabaritos as G, vies_alternativas as V, qualidade_conteudo as QC, controles as C  # noqa: E402


def q5(n=5, g=2, exp="A alternativa A) está errada. A alternativa B) está errada. A alternativa C) está correta. D) e E) erradas por conduta inadequada ao caso apresentado, com base no raciocínio."):
    return dict(id="x-1", materia="medicina", enunciado="Paciente de 58 anos com dor torácica ao esforço. Qual a conduta inicial mais adequada?", gabarito=g,
                alternativas=[f"Conduta clínica número {i} com descrição própria {i * 13}" for i in range(n)], explicacao=exp, referencias=[])


def linha(i, n, g):
    return dict(id=f"r{i:03d}", alt=[f"alt {j} " + "x" * j for j in range(n)], g=g, lote="L", origem="autoral", materia="medicina", topico="m.t", dif="medio",
                cats=["enade"], familia="", idioma="pt-BR", q=dict(id=f"r{i:03d}", alternativas=[f"alt {j}" for j in range(n)], gabarito=g, preserve_option_order=True), raw=False)


class Gabaritos(unittest.TestCase):
    def test_alertas_5_alternativas(self):
        self.assertTrue(any("desvio" in a for a in G.alertas([0] * 100, 20, G.CHI_P01, 5)))
        seq = [i % 5 for i in range(200)]
        self.assertTrue(any("ciclo" in a for a in G.alertas(seq, 40, G.CHI_P01, 5)))
        rnd = random.Random(1); self.assertEqual(G.alertas([rnd.randrange(5) for _ in range(200)], 40, G.CHI_P01, 5), [])

    def test_tabela_separa_4_e_5(self):
        rows = [linha(i, 5, i % 5) for i in range(50)] + [linha(100 + i, 4, i % 4) for i in range(50)]
        L, _, _ = G.tabela(rows, lambda r: "todas", "t", G.CHI_P01)
        dados = [x for x in L if x.startswith("| todas")]
        self.assertEqual(len(dados), 2)
        self.assertTrue(any("| 5 | 50 |" in x for x in dados) and any("| 4 | 50 |" in x for x in dados))
        e5 = next(x for x in dados if "| 5 | 50 |" in x); self.assertIn("20%", e5.split("|")[8])  # coluna E preenchida
        e4 = next(x for x in dados if "| 4 | 50 |" in x); self.assertEqual(e4.split("|")[8].strip(), "-")


class Vies(unittest.TestCase):
    def test_medir_conta_4_e_5(self):
        r = V.medir([linha(1, 4, 0), linha(2, 5, 4), linha(3, 6, 0)])
        self.assertEqual(r["n"], 2)

    def test_posto_numerico_5(self):
        rows = []
        for i in range(60):
            x = linha(i, 5, 0); x["familia"] = "f"; x["alt"] = [str(10 + j) for j in range(5)]; x["g"] = 4; rows.append(x)
        out = V.ranks_numericos(rows)
        self.assertEqual(len(out), 1); self.assertEqual(out[0][4], 5); self.assertEqual(out[0][2], [0, 0, 0, 0, 60])


class Qualidade(unittest.TestCase):
    def test_explicacao_contradiz_gabarito_com_E(self):
        f = QC.avaliar(q5(g=1, exp="A alternativa E está correta porque o raciocínio clínico leva a essa conduta, e as demais não se aplicam ao caso descrito, ao contrário do que se supõe."))
        self.assertTrue(any(x["tipo"] == "explicacao_contradiz_gabarito" for x in f))

    def test_letra_E_ignorada_em_4_alternativas(self):
        f = QC.avaliar(q5(n=4, g=1, exp="A alternativa E está correta em outro contexto, mas aqui o raciocínio clínico leva à alternativa B, e as demais não se aplicam ao caso descrito acima."))
        self.assertFalse(any(x["tipo"] == "explicacao_contradiz_gabarito" for x in f))

    def test_5_alternativas_nao_quebra_e_ambiguidade_ve_a_quinta(self):
        base = "Administrar o fármaco em dose única por via oral após a avaliação clínica completa do paciente e do contexto assistencial"
        x = q5(g=0); x["alternativas"] = [base + " A", base + " B", "Outra conduta completamente diferente e longa o bastante para não ser parecida com as demais", "Mais outra conduta distinta e também extensa para o teste", base + " E"]
        QC.avaliar(x)  # não deve levantar IndexError
        self.assertEqual(QC.avaliar(dict(x, gabarito=5)), [])  # gabarito fora do intervalo: sem avaliação
        self.assertEqual(QC.avaliar(dict(x, alternativas=x["alternativas"] + ["z"])), [])  # 6 alternativas: fora


class Controles(unittest.TestCase):
    def test_mutadores_com_5_alternativas(self):
        for nome, fn in C.MUT.items():
            q = q5(); q["explicacao"] = "Explicação base do item " * 5; q["referencias"] = []
            pool = [dict(q5(), id="o", materia="medicina")]
            fn(q, random.Random(3), pool)  # nenhum levanta IndexError
        q = q5(); r = C.m_distratores_absurdos(q, random.Random(1), [])
        self.assertEqual(len(r["alternativas"]), 5); self.assertEqual(r["alternativas"][2], q5()["alternativas"][2])
        q = C.m_gabarito_trocado(q5(), random.Random(1), []); self.assertIn(q["gabarito"], (0, 1, 3, 4))


class ImpactoNasMateriasAntigas(unittest.TestCase):
    def test_conjuntos_legados_preservados_e_novos_so_do_catalogo(self):
        self.assertLessEqual(qc.NORMATIVAS_LEGADO, qc.NORMATIVAS); self.assertLessEqual(qc.ESPECIALISTA_LEGADO, qc.ESPECIALISTA); self.assertLessEqual(qc.MUTAVEIS_LEGADO, qc.MUTAVEIS)
        antigas = set(qc.carregar_curriculo()); cat = qc.carregar_catalogo()
        for conj, leg in ((qc.NORMATIVAS, qc.NORMATIVAS_LEGADO), (qc.ESPECIALISTA, qc.ESPECIALISTA_LEGADO), (qc.MUTAVEIS, qc.MUTAVEIS_LEGADO)):
            novos = conj - leg
            self.assertTrue(novos <= set(cat))
            self.assertFalse(novos & antigas, "o catálogo não pode alterar o rigor de matéria que já tinha matriz em arquivo")


if __name__ == "__main__": unittest.main()
