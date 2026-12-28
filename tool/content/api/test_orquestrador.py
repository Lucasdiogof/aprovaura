"""Testes locais do orquestrador: runner falso, diretórios temporários, ZERO rede/API. Rode: python test_orquestrador.py"""
import json, os, subprocess, sys, tempfile, unittest
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import orquestrador as o

CHAVE = "sk-ant-TESTE-segredo-1234567890"
AUTORIZ = {"creditos_promocionais_cobrem_claude_p_com_api_key": True, "saldo_nao_pago_esclarecido": True, "sem_forma_de_pagamento_e_sem_recarga_automatica": True}


class Falso:
    def __init__(self, custo=0.1, saida=True, rc=0, texto=None):
        self.custo, self.saida, self.rc, self.texto, self.chamadas = custo, saida, rc, texto, []

    def __call__(self, cmd, input=None, **kw):
        self.chamadas.append((cmd, input))
        if self.saida:
            p = [l for l in input.split("\n") if l.startswith("Saídas")][0].split("['")[1].split("']")[0]
            os.makedirs(os.path.dirname(os.path.join(o.ROOT, p)), exist_ok=True)
            open(os.path.join(o.ROOT, p), "w", encoding="utf-8").write('{"id":"x"}\n{"id":"y"}\n')
        out = self.texto if self.texto is not None else json.dumps({
            "type": "result", "is_error": False, "result": "eco " + CHAVE, "total_cost_usd": self.custo, "num_turns": 3,
            "usage": {"input_tokens": 10, "output_tokens": 20, "cache_read_input_tokens": 5, "cache_creation_input_tokens": 7,
                      "server_tool_use": {"web_search_requests": 1}}, "modelUsage": {"claude-sonnet-5-5": {}}})
        return subprocess.CompletedProcess(cmd, self.rc, out if self.texto is None else out + CHAVE, "")


class T(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.mkdtemp(); o.ROOT = self.d; o.CONTENT = os.path.join(self.d, 'content'); o.ORQ = os.path.join(self.d, "orq")
        os.makedirs(os.path.join(self.d, ".claude", "agents"))
        open(os.path.join(self.d, ".claude", "agents", "aura-conteudo.md"), "w").write("a")
        os.environ["ANTHROPIC_API_KEY"] = CHAVE
        o.gravar_json(o.F("orcamento.json"), {"consumo_externo_usd": 0.0, "teto_global_usd": 10.0, "teto_lote_usd": {"padrao": 5.0}})
        o.gravar_json(o.F("AUTORIZADO"), AUTORIZ)

    def tarefas(self, n=2, qtd=2):
        ts = [o.nova_tarefa(f"t{i}", "producao", "lote-9001", materia="raciocinio_logico", area="x", qtd=qtd, saidas=[f"out/t{i}.jsonl"]) for i in range(n)]
        o.salvar_fila(ts); o.dry_run(); return ts

    def test_cmd_parametros_obrigatorios(self):
        c = o.montar_cmd(o.nova_tarefa("a", "producao", "l", materia="raciocinio_logico"), 1.0, True)
        for k, v in (("--agent", "aura-conteudo"), ("--model", "claude-sonnet-5-5"), ("--effort", "medium"), ("--max-budget-usd", "1.00"), ("--output-format", "json")):
            self.assertEqual(c[c.index(k) + 1], v)
        self.assertIn("-p", c); self.assertNotIn("bypassPermissions", c)

    def test_execucao_completa_e_idempotente(self):
        self.tarefas(); f = Falso(); o.executar(runner=f)
        ts = o.fila(); self.assertTrue(all(t["estado"] == "concluida" for t in ts)); self.assertEqual(len(f.chamadas), 2)
        self.assertEqual(ts[0]["consumo"]["chamadas_web"], 1); self.assertEqual(ts[0]["validacao"]["linhas"], 2)
        self.assertAlmostEqual(o.gasto()["total"], 0.2)
        o.dry_run(); f2 = Falso(); o.executar(runner=f2)
        self.assertEqual(f2.chamadas, [])  # concluídas nunca rodam de novo

    def test_chave_nunca_gravada(self):
        self.tarefas(1); o.executar(runner=Falso())
        for r, _, fs in os.walk(o.ORQ):
            for n in fs: self.assertNotIn(CHAVE, open(os.path.join(r, n), encoding="utf-8", errors="ignore").read())

    def test_sem_dryrun_ou_sem_autorizacao_ou_sem_chave(self):
        o.salvar_fila([o.nova_tarefa("t", "producao", "lote-9001", materia="raciocinio_logico", qtd=5, saidas=["o.jsonl"])])
        f = Falso()
        with self.assertRaises(SystemExit): o.executar(runner=f)  # sem dry-run
        o.dry_run(); os.remove(o.F("AUTORIZADO"))
        with self.assertRaises(SystemExit): o.executar(runner=f)
        o.gravar_json(o.F("AUTORIZADO"), AUTORIZ); del os.environ["ANTHROPIC_API_KEY"]
        with self.assertRaises(SystemExit): o.executar(runner=f)
        self.assertEqual(f.chamadas, [])

    def test_orcamento_bloqueia_novas_tarefas(self):
        o.gravar_json(o.F("orcamento.json"), {"consumo_externo_usd": 0.0, "teto_global_usd": 1.0, "margem": 0.0, "teto_lote_usd": {"padrao": 5.0}})
        self.tarefas(3, qtd=30); f = Falso(custo=0.5); o.executar(runner=f)
        self.assertLess(len(f.chamadas), 3); self.assertLessEqual(o.gasto()["total"], 1.0)

    def test_consumo_externo_desconhecido_bloqueia(self):
        o.gravar_json(o.F("orcamento.json"), {"consumo_externo_usd": None})
        self.tarefas(1); f = Falso(); o.executar(runner=f); self.assertEqual(f.chamadas, [])

    def test_custo_nao_lido_gera_halt(self):
        self.tarefas(2); f = Falso(texto="lixo"); o.executar(runner=f)
        self.assertTrue(os.path.exists(o.F("HALT"))); self.assertEqual(len(f.chamadas), 1)
        with self.assertRaises(SystemExit): o.executar(runner=f)

    def test_erro_financeiro_halt(self):
        self.tarefas(1); o.executar(runner=Falso(texto="Your credit balance is too low", saida=False))
        self.assertTrue(os.path.exists(o.F("HALT")))

    def test_rate_limit_volta_pendente_sem_halt(self):
        self.tarefas(1); o.executar(maxn=1, runner=Falso(texto="429 rate limit", saida=False))
        t = o.fila()[0]; self.assertEqual(t["estado"], "pendente"); self.assertFalse(os.path.exists(o.F("HALT"))); self.assertEqual(o.gasto()["total"], 0)

    def test_saida_preexistente_nao_e_sobrescrita_nem_paga(self):
        self.tarefas(1, qtd=1); os.makedirs(os.path.join(self.d, "out")); open(os.path.join(self.d, "out", "t0.jsonl"), "w").write('{"id":"a"}\n')
        f = Falso(); o.executar(runner=f)
        self.assertEqual(f.chamadas, []); self.assertEqual(open(os.path.join(self.d, "out", "t0.jsonl")).read(), '{"id":"a"}\n')
        self.assertEqual(o.fila()[0]["estado"], "concluida")

    def test_saidas_exclusivas(self):
        o.salvar_fila([o.nova_tarefa(f"t{i}", "producao", "lote-9001", materia="raciocinio_logico", qtd=2, saidas=["mesma.jsonl"]) for i in range(2)])
        o.dry_run(); f = Falso(); o.executar(runner=f)
        self.assertEqual(len(f.chamadas), 1)  # a 2ª reconhece a entrega da 1ª sem chamar
        self.assertTrue(all(t["estado"] == "concluida" for t in o.fila()))

    def test_lock_unico_coordenador(self):
        with o.Coordenador():
            with self.assertRaises(SystemExit):
                with o.Coordenador(): pass

    def test_dependencias_e_retomar(self):
        a = o.nova_tarefa("a", "producao", "lote-9001", materia="raciocinio_logico", qtd=5, saidas=["a.jsonl"])
        b = o.nova_tarefa("b", "producao", "lote-9001", materia="raciocinio_logico", qtd=5, saidas=["b.jsonl"], depende_de=["a"]); b["estado"] = "interrompida"
        o.salvar_fila([a, b])
        self.assertEqual([t["id"] for t in o.elegiveis(o.fila())], ["a"])
        with self.assertRaises(SystemExit): o.liberar("b")
        o.liberar("b", retomar=True); self.assertEqual(o.fila()[1]["estado"], "pendente")

    def test_estimativa(self):
        self.assertGreater(o.nova_tarefa("a", "producao", "l", materia="raciocinio_logico", qtd=40)["orcamento_usd"], 0.5)
        self.assertEqual(o.nova_tarefa("b", "ingest", "l")["orcamento_usd"], 0)

    # ---- recuperação (lote-0005): produção ≠ teoria, entrega parcial, sem itens elegíveis, preservação ----
    def escreve(self, rel, linhas):
        p = os.path.join(self.d, rel); os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, "w", encoding="utf-8").write("".join(json.dumps(l) + chr(10) for l in linhas))

    def estado(self, lote, rows):
        self.escreve(f"content/batches/{lote}/estado/questoes.jsonl", rows)

    def test_questoes_sem_teoria_sao_reconhecidas_e_teoria_vira_tarefa_independente(self):
        t = o.nova_tarefa("0005-x-prod", "producao", "lote-9001", materia="raciocinio_logico", qtd=2, saidas=["a/x.jsonl", "a/x_teoria.jsonl"])
        t["estado"] = "falha"; t["tentativas"] = 1; t["consumo"]["custo_usd"] = 0.47; t["validacao"] = {"ok": False, "motivo": "saida ausente: a/x_teoria.jsonl"}
        ing = o.nova_tarefa("ing", "ingest", "lote-9001", depende_de=["0005-x-prod"])
        self.escreve("a/x.jsonl", [{"id": "1"}, {"id": "2"}]); ts = [t, ing]
        self.assertEqual(o.reconciliar(ts), 1)
        self.assertEqual((t["estado"], t["saidas"], t["tentativas"], t["consumo"]["custo_usd"]), ("concluida", ["a/x.jsonl"], 1, 0.47))  # consumo/tentativas preservados
        self.assertEqual((t["validacao"]["pedagogica"], len(t["historico_estados"])), (False, 1))  # autoria ≠ validação; histórico guardado
        te = next(x for x in ts if x["id"] == "0005-x-teoria")
        self.assertEqual((te["tipo"], te["estado"], te["saidas"], te["depende_de"]), ("teoria", "pendente", ["a/x_teoria.jsonl"], []))
        self.assertIn("NÃO produza teoria", o.prompt(t)); self.assertIn("NÃO produza questões", o.prompt(te)); self.assertIn("PROIBIDO encher", o.prompt(t))
        self.assertEqual([x["id"] for x in o.elegiveis(ts)], ["0005-x-teoria", "ing"])  # ingest não espera pela teoria
        self.assertEqual(o.reconciliar(ts), 0)  # idempotente

    def test_entrega_parcial_gera_complemento_sem_sobrescrever(self):
        t = o.nova_tarefa("p", "producao", "lote-9001", materia="raciocinio_logico", qtd=5, saidas=["a/p.jsonl"]); dep = o.nova_tarefa("ing", "ingest", "lote-9001", depende_de=["p"])
        self.escreve("a/p.jsonl", [{"id": "1"}, {"id": "2"}]); antes = open(os.path.join(self.d, "a/p.jsonl")).read(); ts = [t, dep]
        o.reconciliar(ts)
        c = next(x for x in ts if x["id"] == "p-compl")
        self.assertEqual((t["estado"], c["qtd"], c["saidas"], c["entradas"]), ("concluida", 3, ["a/p_compl.jsonl"], ["a/p.jsonl"]))
        self.assertIn("p-compl", dep["depende_de"]); self.assertEqual(open(os.path.join(self.d, "a/p.jsonl")).read(), antes)
        o.reconciliar(ts); self.assertEqual(sum(x["id"].startswith("p-compl") for x in ts), 1)  # sem complemento de complemento

    def test_entrada_cega_ausente_sem_itens_elegiveis_e_desbloqueio(self):
        self.estado("lote-9001", [{"id": "q1", "area": "a_reparo", "estado": "rejeitada"}, {"id": "q2", "area": "b", "estado": "em_revisao"}])
        blind = o.nova_tarefa("blind", "blind_export", "lote-9001"); blind["estado"] = "concluida"
        ca = o.nova_tarefa("a-cega", "resolucao_cega", "lote-9001", materia="a", area="a_reparo", agente="valida-gabaritos", depende_de=["blind"], entradas=["r/a_reparo_cego.jsonl"], saidas=["r/a_resp.jsonl"])
        cb = o.nova_tarefa("b-cega", "resolucao_cega", "lote-9001", materia="b", area="b", agente="valida-gabaritos", depende_de=["blind"], entradas=["r/b_cego.jsonl"], saidas=["r/b_resp.jsonl"])
        ir = o.nova_tarefa("ingres", "ingest_resolution", "lote-9001", depende_de=["a-cega"]); ca["estado"] = "falha"; ca["checkpoint"] = {"nota": "entrada cega ausente"}
        ts = [blind, ca, cb, ir]; o.reconciliar(ts)
        self.assertEqual(ca["estado"], "sem_itens_elegiveis"); self.assertFalse(os.path.exists(os.path.join(self.d, "r/a_resp.jsonl")))  # nada fabricado
        self.assertEqual(cb["estado"], "falha"); self.assertIn("entrada cega ausente", cb["checkpoint"]["nota"])  # há item elegível mas falta o arquivo: falha real
        self.assertEqual([x["id"] for x in o.elegiveis(ts)], ["ingres"])  # dependência subsequente liberada

    def test_retomada_nao_repete_concluidas_nem_zera_consumo(self):
        self.tarefas(2, qtd=2); f = Falso(); o.executar(runner=f); g = o.gasto()["total"]; n = len(f.chamadas)
        self.assertEqual(n, 2); ts = o.fila(); o.reconciliar(ts); o.salvar_fila(ts); o.dry_run(); f2 = Falso(); o.executar(runner=f2)
        self.assertEqual(f2.chamadas, []); self.assertAlmostEqual(o.gasto()["total"], g); self.assertTrue(all(t["consumo"]["custo_usd"] > 0 for t in o.fila()))


if __name__ == "__main__": unittest.main()
