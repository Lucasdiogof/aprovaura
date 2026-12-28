"""E5b: o orquestrador e a assinatura aceitam `aura-conteudo` (disciplina, categoria, tarefa) e mantêm os `esp-*` e a fila existente. ZERO rede/API."""
import json, os, sys, tempfile, unittest
AQUI = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
sys.path.insert(0, AQUI)
import orquestrador as o
import assinatura as a


class T(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.mkdtemp(); o.ROOT = self.d; o.CONTENT = os.path.join(self.d, "content"); o.ORQ = os.path.join(self.d, "orq")
        ag = os.path.join(self.d, ".claude", "agents"); os.makedirs(ag)
        for n in ("esp-x", "aura-conteudo"): open(os.path.join(ag, n + ".md"), "w").write("a")

    def test_tres_parametros_no_prompt_e_no_comando(self):
        t = o.nova_tarefa("m1", "producao", "lote-9001", materia="medicina", agente="aura-conteudo", categoria="enade", qtd=5, saidas=["out/m1.jsonl"])
        self.assertEqual((t["materia"], t["categoria"], t["tipo"], t["agente"]), ("medicina", "enade", "producao", "aura-conteudo"))
        p = o.prompt(t)
        self.assertIn("disciplina=medicina · categoria=enade · tarefa=producao", p)
        self.assertIn("ctx.py medicina --categoria enade", p)
        c = o.montar_cmd(t, 1.0, True); self.assertEqual(c[c.index("--agent") + 1], "aura-conteudo")

    def test_parametros_invalidos_sao_recusados(self):
        for kw in (dict(materia="medicina", categoria="enem"), dict(materia="medicina"), dict(materia="nao_existe", categoria="enade"), dict(materia="fisica", categoria="xx")):
            with self.assertRaises(ValueError, msg=str(kw)):
                o.nova_tarefa("e", "producao", "lote-9001", agente="aura-conteudo", **kw)

    def test_categoria_unica_e_inferida(self):
        d = json.load(open(o.DISCIPLINAS, encoding="utf-8"))["disciplinas"]
        unica = next(k for k, v in d.items() if len(v["categorias"]) == 1)
        self.assertEqual(o.nova_tarefa("u", "producao", "lote-9001", materia=unica, agente="aura-conteudo")["categoria"], d[unica]["categorias"][0])

    def test_disciplina_sem_esp_cai_no_aura_conteudo_e_esp_continua(self):
        t = o.nova_tarefa("m2", "producao", "lote-9001", materia="medicina", categoria="concurso")
        self.assertEqual(t["agente"], "aura-conteudo")
        self.assertEqual(o.nova_tarefa("x1", "producao", "lote-9001", materia="x")["agente"], "esp-x")  # compatibilidade transitória
        self.assertEqual(o.nova_tarefa("v1", "resolucao_cega", "lote-9001", materia="medicina")["agente"], "valida-gabaritos")  # validador não vira autor

    def test_assinatura_usa_a_disciplina_e_a_categoria(self):
        t = o.nova_tarefa("m3", "producao", "lote-9001", materia="medicina", agente="aura-conteudo", categoria="enade", saidas=["out/m3.jsonl"])
        self.assertIn("ctx.py medicina --categoria enade", a._prompt_completo(t))
        self.assertEqual(a.bloqueio_fonte(t), [])  # medicina não tem exigência normativa de fontes
        e = o.nova_tarefa("x2", "producao", "lote-9001", materia="x", saidas=["out/x2.jsonl"])
        self.assertIn("ctx.py x`", a._prompt_completo(e))  # esp-*: comportamento antigo

    def test_estimativa_agrupa_tarefa_com_aura_conteudo(self):
        import estimativa_grupos as g
        t = o.nova_tarefa("rc1", "recuperacao", "lote-9001", materia="medicina", agente="aura-conteudo", categoria="enade")
        self.assertIn("recuperação", g.grupo(t))

    def test_fila_existente_continua_legivel(self):
        ts = json.load(open(os.path.join(AQUI, "orq", "fila.json"), encoding="utf-8"))["tarefas"]
        self.assertEqual(sum(1 for t in ts if (t["agente"] or "").startswith("esp-")), 309)  # 309 tarefas com esp-*, no total da fila
        agentes = os.path.join(REPO, ".claude", "agents")
        for t in ts:
            self.assertIn(t["tipo"], o.TIPOS, t["id"])
            if t["agente"]:
                self.assertTrue(os.path.exists(os.path.join(agentes, t["agente"] + ".md")), t["id"])
            if o.e_agente_autor(t["agente"]):
                self.assertEqual(o.slug_do_agente(t), t["agente"][4:] if t["agente"].startswith("esp-") else t["materia"])


if __name__ == "__main__": unittest.main()
