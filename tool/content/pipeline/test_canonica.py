"""Regressão da contagem canônica: estados exclusivos, soma = únicas, cadeias de reescrita, retiradas, duplicadas, não-questões."""
import unittest, canonica as c


def q(i, estado, enun, rep=None, lote="lote-0001", materia="m"):
    return {"id": i, "estado": estado, "enunciado": enun, "reparo_de": rep, "_lote": lote, "materia": materia}


class T(unittest.TestCase):
    def test_cadeia_conta_uma_vez_pela_versao_atual(self):
        r = {x["id"]: x for x in [q("a", "rejeitada", "um"), q("b", "rejeitada", "um dois", "a"), q("c", "publicavel", "um dois tres", "b")]}
        t, *_ = c.contar(r, set()); self.assertEqual((t["questoes_unicas"], t["publicavel"], t["rejeitadas_versao_atual"], t["versoes_antigas_substituidas"]), (1, 1, 0, 2))

    def test_soma_dos_estados_igual_unicas_e_excecoes_separadas(self):
        r = {x["id"]: x for x in [q("a", "publicavel", "x1"), q("b", "revisao_especializada_pendente", "x2"), q("c", "rejeitada", "x3"), q("d", "aguardando_revisao", "x4"),
                                  q("e", "desatualizada", "x5"), q("f", "publicavel", "X1!"), {"id": "g", "estado": "rejeitada", "_lote": "lote-0001"}, q("h", "publicavel", "no legado")]}
        t, *_ = c.contar(r, {"no legado"})
        self.assertEqual(t["publicavel"] + t["aguardando_revisao_humana"] + t["rejeitadas_versao_atual"] + t["em_aberto"] + t["bloqueada_qualidade"], t["questoes_unicas"])
        self.assertEqual((t["questoes_unicas"], t["retiradas_desatualizadas"], t["duplicadas_entre_atuais"], t["duplicadas_do_acervo_legado"], t["nao_questoes_fora_da_contagem"]), (4, 1, 1, 1, 1))

    def test_bloqueio_de_qualidade_sai_dos_publicaveis(self):
        r = {x["id"]: x for x in [q("a", "publicavel", "u1"), q("b", "publicavel", "u2")]}
        t, *_ = c.contar(r, set(), {"a": "erro"}); self.assertEqual((t["publicavel"], t["bloqueada_qualidade"], t["questoes_unicas"]), (1, 1, 2))

    def test_base_real_fecha_a_conta(self):
        t, *_ = c.contar(c.carregar())
        self.assertEqual(t["publicavel"] + t["aguardando_revisao_humana"] + t["rejeitadas_versao_atual"] + t["em_aberto"] + t["bloqueada_qualidade"], t["questoes_unicas"])
        self.assertEqual(t["questoes_unicas"] + t["rejeitadas_por_duplicidade_semantica"] + t["retiradas_desatualizadas"] + t["duplicadas_entre_atuais"] + t["duplicadas_do_acervo_legado"], t["linhagens"])
        self.assertEqual(t["versoes_de_questoes"] + t["nao_questoes_fora_da_contagem"], t["linhas_registradas"])


if __name__ == "__main__": unittest.main()
