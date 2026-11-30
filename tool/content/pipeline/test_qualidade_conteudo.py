import os, sys, unittest
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qualidade_conteudo as Q, qc


def mk(**k):
    q = dict(enunciado="Qual é o resultado de 2 + 2 no sistema decimal usual?", alternativas=["Três", "Quatro unidades", "Cinco", "Seis"], gabarito=1,
             explicacao="Somando duas unidades a outras duas obtém-se quatro, pois 2 + 2 = 4. As demais alternativas erram a soma ao contar de forma incorreta.", materia="matematica")
    q.update(k); return q


def tipos(q): return {f["tipo"] for f in Q.avaliar(q)}


class T(unittest.TestCase):
    def test_limpa_nao_gera_alta(self):
        self.assertFalse([f for f in Q.avaliar(mk()) if f["severidade"] == "alta"])

    def test_identicas_e_sinais_preservados(self):
        self.assertIn("alternativas_repetidas", tipos(mk(alternativas=["66", "66", "67", "68"])))
        self.assertNotIn("alternativas_repetidas", tipos(mk(alternativas=["+76 kJ/mol", "-76 kJ/mol", "+210 kJ/mol", "-1856 kJ/mol"])))  # sinal importa
        self.assertNotIn("alternativas_repetidas", tipos(mk(alternativas=["Entreguei a carta à Maria.", "Entreguei a carta a Maria.", "Entreguei a carta há Maria.", "Entreguei a carta Maria."], materia="portugues")))  # crase importa

    def test_so_pontuacao(self):
        f = Q.avaliar(mk(alternativas=["Os alunos que estudaram, passaram.", "Os alunos, que estudaram passaram.", "Os alunos que estudaram passaram.", "Alunos passaram."], materia="matematica"))
        self.assertTrue(any(x["tipo"] == "alternativas_quase_repetidas" and x["severidade"] == "media" for x in f))
        f = Q.avaliar(mk(alternativas=["Os alunos que estudaram, passaram.", "Os alunos, que estudaram passaram.", "Os alunos que estudaram passaram.", "Alunos passaram."], materia="portugues"))
        self.assertTrue(all(x["severidade"] == "baixa" for x in f if x["tipo"] == "alternativas_quase_repetidas"))

    def test_imagem_texto_placeholder(self):
        self.assertIn("dependente_de_imagem", tipos(mk(enunciado="Observe a figura abaixo e indique o tipo de triângulo representado nela.")))
        self.assertNotIn("dependente_de_imagem", tipos(mk(enunciado="Qual a altura da imagem formada por uma lente convergente de foco 10 cm?")))  # óptica não é recurso visual
        self.assertIn("dependente_de_texto", tipos(mk(enunciado="No mesmo texto sobre transporte público, qual argumento o autor usa?")))
        self.assertNotIn("dependente_de_texto", tipos(mk(enunciado="Leia o trecho autoral: 'Desde que chegou ao bairro, o homem foi mudando aos poucos.' A visão é:")))
        self.assertIn("placeholder", tipos(mk(enunciado="Complete [...] a frase corretamente com o termo adequado ao contexto.")))

    def test_truncado_so_com_alternativas_sentenca(self):
        aberto = mk(enunciado="Entre COBIT e ITIL em uma organização, é correto afirmar que", alternativas=["o COBIT define objetivos de governança", "o ITIL é uma norma", "ambos são leis", "nenhum deles existe"])
        self.assertNotIn("enunciado_truncado", tipos(aberto))
        frases = mk(enunciado="O texto sintetiza o tema do trecho e a ideia central é", alternativas=["A ideia é o consumo.", "A ideia é o lazer.", "A ideia é o preço.", "A ideia é o clima."])
        self.assertIn("enunciado_truncado", tipos(frases))

    def test_contradicao_explicacao(self):
        q = mk(alternativas=["8", "10", "12", "14"], gabarito=0, enunciado="Quanto é 5 + 5 no sistema decimal?", explicacao="Somando 5 e 5, o valor correto é 10, pois cada parcela vale cinco. As demais alternativas erram a conta.")
        f = [x for x in Q.avaliar(q) if x["tipo"] == "explicacao_contradiz_gabarito"]
        self.assertTrue(f and f[0]["severidade"] == "alta" and f[0]["opcao_sugerida"] == 1)
        q = mk(explicacao="A alternativa B é incorreta. A alternativa C é a correta porque soma duas parcelas iguais a 2 e obtém quatro unidades.", gabarito=1)
        self.assertIn("explicacao_contradiz_gabarito", tipos(q))

    def test_desatualizada(self):
        self.assertIn("desatualizada", tipos(mk(enunciado="Segundo a Lei 8.666/93, qual a modalidade de licitação para obras de grande vulto?")))
        self.assertNotIn("desatualizada", tipos(mk(enunciado="A Lei 8.666/93 foi revogada pela Lei 14.133/2021, que trouxe qual modalidade nova?")))
        self.assertIn("desatualizada", tipos(mk(enunciado="Plutão é o nono planeta do Sistema Solar segundo a astronomia usual?")))

    def test_pistas_exigem_duas(self):
        longa = mk(alternativas=["Curta um", "Curta dois", "Curta três", "Uma alternativa bem mais longa, detalhada e específica, com enumeração"], gabarito=3)
        self.assertIn("pista_de_formato", tipos(longa))
        self.assertNotIn("pista_de_formato", tipos(mk(alternativas=["Resposta número um aqui", "Resposta número dois aqui", "Resposta número três aqui", "Resposta número quatro aqui."], gabarito=3)) )  # só ponto final = 1 pista

    def test_todas_anteriores(self):
        self.assertIn("todas_as_anteriores", tipos(mk(alternativas=["Um", "Dois", "Três", "Todas as anteriores"])))
        self.assertNotIn("todas_as_anteriores", tipos(mk(alternativas=["Benefício para ambas as espécies", "Dois", "Três", "Quatro"])))

    def test_hook_qc(self):
        e, w = qc.conteudo(mk(alternativas=["66", "66", "67", "68"]))
        self.assertTrue(any("alternativas_repetidas" in x for x in e))
        e, w = qc.conteudo(mk()); self.assertFalse(e)

    def test_invalida_nao_quebra(self):
        self.assertEqual(Q.avaliar({"alternativas": ["a"], "gabarito": 0}), [])


if __name__ == "__main__": unittest.main()
