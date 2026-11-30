"""Testes da regra de classificação da revisão por agentes (sem rede, sem banco). Rodar: python -m unittest tool/content/revisao_agentes/test_revisao_agentes.py"""
import os, sys, unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import revisao_agentes as R  # noqa: E402

EXPL = "A alternativa correta decorre do dispositivo lido; as demais confundem institutos distintos e por isso estão erradas, conforme explicado no texto da norma e na doutrina consolidada sobre o tema."
Q = {"id": "X-1", "materia": "dir_penal", "origem": "autoral", "enunciado": "Qual é a resposta correta?", "alternativas": ["a", "b", "c", "d"], "gabarito": 1, "explicacao": EXPL, "dificuldade": "facil"}
FV = [{"fonte": "cp", "dispositivo": "art. 1", "texto_conferido": "Não há crime sem lei anterior que o defina."}]


def r1(**k): return {"id": "X-1", "classificacao": "aprovada", "gabarito_resolvido": 1, "ambiguidade": False, "vigencia": "ok", "fontes_verificadas": FV, "parecer": "ok", **k}
def r2(**k): return {"id": "X-1", "resposta": 1, "ambigua": False, "distratores": "bons", "vigencia": "ok", **k}


class T(unittest.TestCase):
    def test_concordancia_aprova(self):
        self.assertEqual(R.classificar(Q, r1(), r2(), None, True)[0], "aprovada")

    def test_sem_r2_nunca_aprova(self):
        self.assertEqual(R.classificar(Q, r1(), None, None, True)[0], "revisao_humana")

    def test_r2_cego_diverge_pede_r3_e_persistindo_bloqueia(self):
        cl, _, pr = R.classificar(Q, r1(), r2(resposta=2), None, True)
        self.assertEqual((cl, pr), ("revisao_humana", True))
        self.assertEqual(R.classificar(Q, r1(), r2(resposta=2), r2(resposta=2), True)[0], "revisao_humana")  # persiste: bloqueada
        self.assertEqual(R.classificar(Q, r1(), r2(resposta=2), r2(resposta=1), True)[0], "aprovada")  # R3 desempata a favor

    def test_normativa_sem_fonte_local_vai_para_humano(self):
        self.assertEqual(R.classificar(Q, r1(fontes_verificadas=[]), r2(), None, True)[0], "revisao_humana")
        self.assertEqual(R.classificar(Q, r1(vigencia="nao_verificavel"), r2(), None, True)[0], "revisao_humana")
        self.assertEqual(R.classificar(Q, r1(fontes_verificadas=[], vigencia="n/a"), r2(vigencia="n/a"), None, False)[0], "aprovada")  # não normativa

    def test_vigencia_duvidosa_do_r2_bloqueia_normativa(self):
        self.assertTrue(R.classificar(Q, r1(), r2(vigencia="duvida"), None, True)[2])

    def test_distratores_fracos_vira_reescrita(self):
        self.assertEqual(R.classificar(Q, r1(), r2(distratores="fracos"), None, True)[0], "reescrita")

    def test_r1_inconsistente_ou_ambiguo(self):
        self.assertEqual(R.classificar(Q, r1(gabarito_resolvido=0), r2(), None, True)[0], "revisao_humana")
        self.assertEqual(R.classificar(Q, r1(ambiguidade=True), r2(), None, True)[0], "revisao_humana")

    def test_duplicata_rejeita_e_origem_de_terceiro_bloqueia(self):
        self.assertEqual(R.classificar(Q, r1(), r2(), None, True, dup="banco:1:enunciado_identico:1.00")[0], "rejeitada")
        self.assertEqual(R.classificar({**Q, "origem": "prova_anterior_banca"}, r1(), r2(), None, True)[0], "revisao_humana")

    def test_nao_aprovada_do_r1_nao_e_promovida(self):
        for c in ("reescrita", "revisao_humana", "rejeitada"): self.assertEqual(R.classificar(Q, r1(classificacao=c), r2(), None, True)[0], c)

    def test_correcao_do_r1_vale_para_o_texto_final(self):
        t = R.texto_final(Q, r1(correcao={"alternativas": ["w", "x", "y", "z"], "gabarito": 3}))
        self.assertEqual((t["alternativas"][3], t["gabarito"]), ("z", 3))
        self.assertEqual(R.classificar(Q, r1(correcao={"alternativas": ["w", "x", "y", "z"], "gabarito": 3}, gabarito_resolvido=3), r2(resposta=3), None, True)[0], "aprovada")

    def test_checagens_formais(self):
        t = dict(R.texto_final(Q, r1()))
        self.assertEqual(R.checagens(t), [])
        self.assertIn("explicacao_curta", R.checagens({**t, "explicacao": "curta"}))
        self.assertIn("alternativas_repetidas_ou_vazias", R.checagens({**t, "alternativas": ["a", "a", "c", "d"]}))
        self.assertIn("alternativa_todas_nenhuma_anteriores", R.checagens({**t, "alternativas": ["a", "b", "c", "Todas as anteriores"]}))

    def test_revisor_tipo_sempre_agente_ia(self):
        self.assertEqual(R.REVISOR_TIPO, "agente_ia")


if __name__ == "__main__":
    unittest.main()
