"""E5c: qc.py (catálogo de 120, enade, 4 ou 5 alternativas, preserve_option_order) e revisão ENADE no orquestrador. Sem rede, sem banco."""
import os, sys, unittest

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI); sys.path.insert(0, os.path.join(AQUI, "..", "pipeline"))
import orquestrador as o, qc, embaralhar  # noqa: E402

EXP = ("Paciente com dor torácica. A alternativa A) está errada porque ignora o risco; a alternativa B) está correta pois segue a diretriz; "
       "C) e D) falham por conduta inadequada ao caso apresentado. Explicação longa o bastante para passar de duzentos caracteres, sem enchimento, só contextualizando o raciocínio.")


def q(mat="medicina", cats=("enade",), n=4, **k):
    d = dict(id="x-001", materia=mat, topico=mat + (".Pediatria" if mat == "medicina" else ".tema"), categorias=list(cats), dificuldade="medio", gabarito=1, explicacao=EXP, origem="autoral",
             enunciado="Homem de 58 anos, hipertenso e tabagista, procura a unidade de saúde com dor torácica opressiva ao esforço. Qual a conduta inicial mais adequada?",
             alternativas=[f"Conduta clínica número {i} com descrição própria {i * 13}" for i in range(n)], data_referencia="2026-12-28")
    d.update(k); return d


def erros(x): return qc.estrutura(x)[0]


class QcE5c(unittest.TestCase):
    def test_catalogo_120_e_enade(self):
        self.assertEqual(len(qc.carregar_catalogo()), 120)
        self.assertIn("enade", qc.CATEGORIAS)

    def test_medicina_enade_4_e_5_alternativas(self):
        self.assertEqual(erros(q(n=4, topico="medicina.Pediatria")), [])
        self.assertEqual(erros(q(n=5, topico="medicina.Pediatria", gabarito=4, explicacao=EXP.replace("B) está correta", "E) está correta"))), [])

    def test_alternativas_fora_de_4_ou_5(self):
        self.assertIn("alternativas_nao_4_ou_5", erros(q(n=6)))
        self.assertIn("alternativas_nao_4_ou_5", erros(q(n=3)))
        self.assertIn("gabarito_fora_do_intervalo", erros(q(n=4, gabarito=4)))

    def test_enade_nao_compartilha(self):
        self.assertIn("enade_nao_compartilha", erros(q(cats=("enade", "concurso"))))

    def test_categoria_fora_da_disciplina(self):
        self.assertTrue(any(e.startswith("categoria_fora_da_materia") for e in erros(q("fisica", ("concurso",)))))
        self.assertIn("materia_desconhecida:inexistente", erros(q("inexistente")))

    def test_topico_de_disciplina_nova(self):
        self.assertIn("topico_nao_conferido:matriz_no_servidor", qc.estrutura(q("odontologia", topico="odontologia.tema"))[1])  # sem matriz em arquivo
        self.assertTrue(any(e.startswith("topico_desconhecido") for e in erros(q("odontologia", topico="odontologia."))))

    def test_materia_antiga_continua_exigindo_referencia(self):
        self.assertIn("sem_referencia_normativa", erros(q("dir_penal")))

    def test_preserve_option_order(self):
        self.assertIn("preserve_option_order_invalido", erros(q(preserve_option_order="sim")))
        x = q(preserve_option_order=True)
        self.assertEqual(erros(x), [])
        self.assertEqual(embaralhar.aplicar(x)["alternativas"], x["alternativas"])
        self.assertFalse(embaralhar.aplicar(x)["embaralhada"])
        self.assertNotEqual(qc.content_hash(x), qc.content_hash(q()))
        self.assertEqual(qc.content_hash(q()), qc.content_hash(q(preserve_option_order=False)))

    def test_export_sql_leva_preserve_option_order(self):
        with open(os.path.join(AQUI, "..", "pipeline", "run.py"), encoding="utf-8") as f: src = f.read()
        self.assertIn("difficulty, preserve_option_order, provenance", src)
        self.assertIn("q.get('preserve_option_order')", src)


class OrquestradorEnade(unittest.TestCase):
    def test_tipo_revisao_enade(self):
        self.assertEqual(o.TIPOS["revisao_enade"][0], "revisor-enade")
        self.assertTrue(os.path.exists(os.path.join(AQUI, "..", "..", "..", ".claude", "agents", "revisor-enade.md")))

    def test_prompt_da_revisao_enade_e_classificacao(self):
        t = dict(id="r", tipo="revisao_enade", lote="lote-9005", materia="medicina", area="medicina", qtd=5, categoria="enade", objetivo="x", extra={},
                 entradas=["tool/content/batches/lote-9005/autoria/medicina.jsonl"], saidas=["tool/content/batches/lote-9005/revisao/medicina_revisao.jsonl"], agente="revisor-enade")
        p = o.prompt(t)
        self.assertIn("REVISÃO ENADE", p); self.assertIn("docs/content/categorias/enade.md", p)
        t2 = dict(t, tipo="classificacao", agente="revisor-pedagogico")
        self.assertIn("enem/vestibular/concurso/enade", o.prompt(t2))
        self.assertIn("0-4 se a questão tiver 5 alternativas", o.prompt(dict(t, tipo="resolucao_cega", agente="valida-gabaritos")))


if __name__ == "__main__": unittest.main()
