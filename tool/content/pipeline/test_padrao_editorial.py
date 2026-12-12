"""python -m unittest discover -s tool/content/pipeline -p "test_padrao_editorial.py" """
import os, sys, unittest
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
import padrao_editorial as P

def n(p, o, e="Explicação.", loc="pt-BR", qid=""): return P.normalizar(p, o, e, loc, qid)

class Padrao(unittest.TestCase):
    def test_inicial_minuscula_rejeita_sempre_mas_excecoes_passam(self):
        q = {"id": "t", "idioma": "pt-BR", "enunciado": "Qual teoria explica esse quadro?", "explicacao": "Explicação.",
             "alternativas": ["a anomia, de Durkheim", "O controle social", "A associação diferencial", "A subcultura delinquente"]}
        self.assertIn("editorial:maiuscula_alternativa", P.avaliar(q)[0])
        ok = {**q, "enunciado": "Qual é o resultado?", "alternativas": ["x² + 2x", "x² − 1", "2x", "x"]}
        self.assertEqual(P.avaliar(ok)[0], [])

    def test_capitaliza_independentes(self):
        r = n("Qual teoria explica esse quadro?", ["a anomia, de Durkheim", "o controle social", "a associação diferencial", "a subcultura delinquente"])
        self.assertEqual([x[0] for x in r["options"]], list("AOAA"))
    def test_nao_capitaliza_completacao(self):
        o = ["adoção de uma escola única", "ruptura com a tradição", "fidelidade ao passado", "indiferença ao tema"]
        for p in ("A literatura contemporânea caracteriza-se por:", "Segundo a teoria, o problema é de", "Os fatores incluem ______."):
            self.assertEqual(n(p, o)["options"], o, p)
    def test_excecoes_matematica_codigo_unidade(self):
        for o in (["x² + 2x", "x² − 1", "2x", "x"], ["whoami", "ls -l", "pwd", "cd .."], ["pH = 7", "pH < 7", "pH > 7", "pH = 0"], ["a² + b²", "a + b", "ab", "a/b"], ["mRNA", "tRNA", "rRNA", "DNA"], ["α = 2", "β = 3", "γ = 4", "δ = 5"]):
            self.assertEqual(n("Qual é o resultado?", o)["options"], o, o)
    def test_conjunto_tudo_ou_nada(self):
        o = ["kill -9 1234", "o processo termina", "x = 1", "outro"]
        self.assertEqual(n("Qual comando?", o)["options"], o)
    def test_colon_so_maioria_maiuscula(self):
        self.assertEqual(n("É correto afirmar:", ["A tem vantagem", "B tem vantagem", "C não tem", "custo médio é igual"])["options"][3][0], "C")
        o = ["adotar a regra", "ignorar a regra", "revogar a regra", "Aplicar a regra"]
        self.assertEqual(n("O gestor deve:", o)["options"], o)
    def test_ponto_final_frases(self):
        r = n("Qual afirmação é correta?", ["A loja está encerrando suas atividades hoje", "A loja não vende mais nada aqui", "O gerente é o dono da loja inteira", "Há uma promoção válida somente hoje"])
        self.assertTrue(all(x.endswith(".") for x in r["options"]))
    def test_ponto_final_fragmentos_e_numeros_intactos(self):
        for o in (["R$ 4.333,33", "R$ 6.000,00", "R$ 1.000,00", "R$ 2.000,00"], ["África do Sul", "Nigéria", "Egito", "Quênia"], ["Reino Unido", "França", "Itália", "Espanha etc."]):
            self.assertEqual(n("Qual é o valor?", o)["options"], o)
    def test_ponto_misto_com_interrogacao_preservado(self):
        o = ["Tá na cara que piora porque ninguém liga.", "A parada é que o governo não faz nada.", "A gente vê que vai mal, né?", "A ausência de políticas agrava o problema."]
        self.assertEqual(n("Qual está formal?", o)["options"], o)
    def test_ponto_misto_remove_em_fragmentos(self):
        r = n("Qual país?", ["Brasil.", "Chile", "Peru", "Cuba"])
        self.assertEqual(r["options"], ["Brasil", "Chile", "Peru", "Cuba"])
    def test_espacos_e_simbolos(self):
        r = n("Qual é  o valor ,  hoje ?", ["12 km", "10 x 4 = 40", "100 - 40 = 60", "2010 - 2015"], "Calcule 3 x 4 = 12 e 10 - 4 = 6 .")
        self.assertEqual(r["prompt"], "Qual é o valor, hoje?")
        self.assertEqual(r["options"][:3], ["12 km", "10 × 4 = 40", "100 − 40 = 60"]); self.assertEqual(r["options"][3], "2010 - 2015")
        self.assertEqual(r["explanation"], "Calcule 3 × 4 = 12 e 10 − 4 = 6.")
    def test_es_percentual_e_comando_intacto(self):
        self.assertEqual(n("¿Cuánto es el 90 %?", ["90 %", "10 %", "5 %", "1 %"], "x", "es")["prompt"], "¿Cuánto es el 90%?")
        self.assertEqual(n("Rode: ls /etc | wc -l ?", ["a", "b", "c", "d"])["prompt"], "Rode: ls /etc | wc -l ?")
    def test_pontual_so_no_id(self):
        self.assertEqual(n("x?", ["Helio Gracie", "b", "c", "d"], qid="70aa556a-1")["options"][0], "Hélio Gracie")
        self.assertEqual(n("x?", ["Helio Gracie", "b", "c", "d"], qid="zzzz")["options"][0], "Helio Gracie")
    def test_invariantes_e_idempotencia(self):
        a = {"prompt": "Qual é?", "options": ["o um 1,5", "o dois 2,0", "o três", "o quatro"], "explanation": "Vale 1,5 x 2 = 3."}
        r = n(a["prompt"], a["options"], a["explanation"]); d = {k: r[k] for k in a}
        self.assertEqual(P.invariantes(a, d), [])
        self.assertEqual(P.auditar(d["prompt"], d["options"], d["explanation"]), [])
        self.assertTrue(P.invariantes(a, {**d, "explanation": "Vale 1,6 × 2 = 3."}))
        self.assertTrue(P.invariantes(a, {**d, "options": d["options"][:3]}))
    def test_sobrescritos_subscritos(self):
        f = lambda t: P.sobrescritos(t)[0]
        self.assertEqual(f("g = 10 m/s2 e 1000 kg/m3, 6,6 x 10^-34"), "g = 10 m/s² e 1000 kg/m³, 6,6 x 10⁻³⁴")
        self.assertEqual(f("(1+i)^n = 2^5; 1s2 2s2 2p6"), "(1+i)ⁿ = 2⁵; 1s² 2s² 2p⁶")
        self.assertEqual(f("H2O + CO2 -> H2CO3; Ca(OH)2; N2(g)"), "H₂O + CO₂ -> H₂CO₃; Ca(OH)₂; N₂(g)")
        self.assertEqual(f("Fe2+, S2- e [H+] [OH-]"), "Fe²⁺, S²⁻ e [H⁺] [OH⁻]")
        self.assertEqual(f("a_n = a_1 + (n - 1) r; log_10(100)"), "aₙ = a₁ + (n - 1) r; log₁₀(100)")
    def test_sobrescritos_preserva(self):
        for t in ["A1 = 12 e B2*$E$1", "Q1, Q3 e P2: 100", "COP28, H1N1, PS5, B2B, F2", "10-3*2 = 4", "v_y e a_1 juntos", "SELECT data_nasc FROM a_id", "`H2O` em código"]:
            self.assertEqual(P.sobrescritos(t)[0], t, t)
    def test_sobrescritos_pontual_e_invariantes(self):
        r = n("x?", ["q2 = 0,04", "b", "c", "d"], "q2", qid="d1d704a5-1")
        self.assertEqual(r["options"][0], "q² = 0,04")
        a = {"prompt": "g = 10 m/s2", "options": ["H2O", "b", "c", "d"], "explanation": "10^-3"}
        r = n(a["prompt"], a["options"], a["explanation"]); d = {k: r[k] for k in a}
        self.assertEqual(P.invariantes(a, d), [])
        self.assertEqual(P.auditar(d["prompt"], d["options"], d["explanation"]), [])
        self.assertTrue(P.invariantes(a, {**d, "explanation": "10⁻⁴"}))
    def test_gancho_pipeline(self):
        q = {"enunciado": "Qual é?", "alternativas": ["o valor um do total", "o valor dois do total", "o valor três do total", "o valor quatro do total"], "explicacao": "ok", "idioma": "pt-BR"}
        err, avi = P.avaliar(q)
        self.assertIn("editorial:maiuscula_alternativa", err)  # permanente: não depende de AURA_EDITORIAL_ESTRITO
        self.assertEqual(P.avaliar(P.normalizar_q(q)), ([], []))

if __name__ == "__main__": unittest.main()
