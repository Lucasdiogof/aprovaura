"""Testes locais do modo assinatura (fila compartilhada com o modo API). ZERO rede/API. Rode: python test_assinatura.py"""
import json, os, sys, tempfile, unittest
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import orquestrador as o
import assinatura as a

AUTORIZ = {"creditos_promocionais_cobrem_claude_p_com_api_key": True, "saldo_nao_pago_esclarecido": True, "sem_forma_de_pagamento_e_sem_recarga_automatica": True}


class T(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.mkdtemp(); o.ROOT = self.d; o.CONTENT = os.path.join(self.d, "content"); o.ORQ = os.path.join(self.d, "orq")
        os.makedirs(os.path.join(self.d, ".claude", "agents")); open(os.path.join(self.d, ".claude", "agents", "aura-conteudo.md"), "w").write("a")
        os.environ.pop("ANTHROPIC_API_KEY", None)  # o modo assinatura nunca depende de chave
        o.gravar_json(o.F("orcamento.json"), {"consumo_externo_usd": 0.0, "teto_global_usd": 10.0, "teto_lote_usd": {"padrao": 5.0}})
        o.gravar_json(o.F("AUTORIZADO"), AUTORIZ)
        self.uso = o.F("uso.jsonl"); open(self.uso, "w").write(json.dumps({"em": "2026-11-27T10:00:00", "tarefa": "antiga", "lote": "lote-9001", "materia": "x", "agente": "aura-conteudo", "custo_usd": 1.2345}) + "\n")
        self.uso_antes = open(self.uso, encoding="utf-8").read()

    def fila(self, n=2):
        ts = [o.nova_tarefa(f"t{i}", "producao", "lote-9001", materia="raciocinio_logico", area="x", qtd=2, saidas=[f"out/t{i}.jsonl"]) for i in range(n)]
        ts.append(o.nova_tarefa("dep", "producao", "lote-9001", materia="raciocinio_logico", area="x", qtd=1, saidas=["out/dep.jsonl"], depende_de=["t0"]))
        o.salvar_fila(ts); return ts

    def entrega(self, i, linhas=2):
        p = os.path.join(o.ROOT, f"out/{i}.jsonl"); os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, "w", encoding="utf-8").write("".join('{"id":"q%d"}\n' % k for k in range(linhas)))

    def t(self, i): return next(x for x in o.fila() if x["id"] == i)

    def test_reservar_entregar_desbloqueia_sem_tocar_historico_financeiro(self):
        self.fila(); self.assertEqual(a.reservar(["t0", "dep"]), ["t0"])  # dep depende de t0
        t0 = self.t("t0"); self.assertEqual((t0["estado"], t0["modo"], t0["tentativas"]), ("em_execucao", "assinatura", 1))
        self.assertTrue(os.path.exists(os.path.join(o.ORQ, "tmp", "t0", "PROMPT.md")))
        self.entrega("t0"); a.entregar("t0"); self.assertEqual(self.t("t0")["estado"], "concluida")
        self.assertEqual(a.reservar(["dep"]), ["dep"])  # dependência liberada
        self.assertEqual(open(self.uso, encoding="utf-8").read(), self.uso_antes)  # histórico de API intacto
        self.assertAlmostEqual(o.gasto()["total"], 1.2345)
        lg = [json.loads(l) for l in open(o.F(a.USO_ASSINATURA), encoding="utf-8")]
        self.assertEqual((lg[0]["tarefa"], lg[0]["modo"], lg[0]["custo_usd"]), ("t0", "assinatura", 0.0))
        self.assertEqual(self.t("t0")["consumo"]["custo_usd"], 0.0)

    def test_entrega_invalida_volta_e_esgota_tentativas(self):
        self.fila(1); a.reservar(["t0"]); a.entregar("t0")  # sem saída
        self.assertEqual(self.t("t0")["estado"], "pendente"); a.reservar(["t0"]); a.entregar("t0")
        self.assertEqual(self.t("t0")["estado"], "falha")

    def test_exclusao_mutua_api_recusa_com_reserva_de_assinatura(self):
        self.fila(1); a.reservar(["t0"]); os.environ["ANTHROPIC_API_KEY"] = "sk-ant-TESTE-x"
        try:
            o.dry_run()
            with self.assertRaises(SystemExit) as c: o.executar(runner=lambda *x, **k: self.fail("não pode chamar agente"))
            self.assertIn("assinatura", str(c.exception))
        finally: os.environ.pop("ANTHROPIC_API_KEY", None)
        self.assertEqual(self.t("t0")["estado"], "em_execucao")  # não foi 'interrompida' pelo modo API

    def test_assinatura_bloqueada_enquanto_api_segura_o_lock(self):
        self.fila(1)
        with o.Coordenador():
            a.Trava.__init__.__defaults__ = (1,)
            try:
                with self.assertRaises(SystemExit): a.reservar(["t0"])
            finally: a.Trava.__init__.__defaults__ = (20,)
        self.assertEqual(self.t("t0")["estado"], "pendente")

    def test_saida_em_uso_nao_reserva_duas_vezes(self):
        ts = [o.nova_tarefa(i, "producao", "lote-9001", materia="raciocinio_logico", area="x", qtd=1, saidas=["out/mesma.jsonl"]) for i in ("a", "b")]
        o.salvar_fila(ts); self.assertEqual(a.reservar(["a", "b"]), ["a"])

    def test_soltar_volta_pendente_sem_perder_tentativa(self):
        self.fila(1); a.reservar(["t0"]); a.soltar(); t = self.t("t0")
        self.assertEqual((t["estado"], t["tentativas"]), ("pendente", 1))

    def test_tarefa_reservada_pela_api_nao_e_entregue_como_assinatura(self):
        ts = self.fila(1); ts[0]["estado"] = "em_execucao"; ts[0]["modo"] = "api"; o.salvar_fila(ts)
        with self.assertRaises(SystemExit): a.entregar("t0")

    def test_gates_recusa_com_reserva_em_voo(self):
        self.fila(1); a.reservar(["t0"])
        with self.assertRaises(SystemExit): a.gates()

    def test_recuperacao_descartes_nao_conta_como_producao(self):
        t = o.nova_tarefa("r", "recuperacao", "lote-9001", materia="raciocinio_logico", area="x", qtd=3, saidas=["out/r.jsonl", "out/r_descartes.jsonl"])
        os.makedirs(os.path.join(o.ROOT, "out"), exist_ok=True)
        open(os.path.join(o.ROOT, "out/r.jsonl"), "w").write(""); open(os.path.join(o.ROOT, "out/r_descartes.jsonl"), "w").write('{"id":"1","motivo":"m"}\n{"id":"2","motivo":"m"}\n')
        v = o.validar_saida(t); self.assertTrue(v["ok"]); self.assertEqual((v["linhas"], v["descartes"]), (0, 2)); self.assertNotIn("parcial", v)
        os.remove(os.path.join(o.ROOT, "out/r_descartes.jsonl")); open(os.path.join(o.ROOT, "out/r_descartes.jsonl"), "w").write("")
        self.assertFalse(o.validar_saida(t)["ok"])

    def test_saida_json_unica_valida_e_vazia_falha(self):
        t = o.nova_tarefa("d", "fontes_dossie", "lote-9001", materia="raciocinio_logico", area="x", qtd=0, saidas=["out/d.json"])
        os.makedirs(os.path.join(o.ROOT, "out"), exist_ok=True); p = os.path.join(o.ROOT, "out/d.json")
        open(p, "w").write('{"fontes": [1]}'); self.assertTrue(o.validar_saida(t)["ok"])
        open(p, "w").write('{}'); self.assertFalse(o.validar_saida(t)["ok"])

    def test_dependencia_apos_voltar_ao_modo_api(self):
        """Tarefa concluída por assinatura continua 'concluida' e satisfaz dependências para o modo API."""
        self.fila(1); a.reservar(["t0"]); self.entrega("t0"); a.entregar("t0")
        ts = o.fila(); por = {x["id"]: x for x in ts}
        self.assertTrue(o.dep_ok(por["dep"], por)); self.assertEqual([x["id"] for x in o.elegiveis(ts)], ["dep"])


if __name__ == "__main__": unittest.main()
