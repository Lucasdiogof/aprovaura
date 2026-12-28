"""E5h: migration/rollback/checkup do vínculo ENADE dos nós de medicina (NÃO aplicados) e salvaguardas do piloto. Estático: sem banco, sem rede."""
import json, os, re, unittest

AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
MIG = os.path.join(RAIZ, "supabase", "migrations", "20270121000100_e5h_medicina_nodes_enade.sql")
DOWN = os.path.join(RAIZ, "supabase", "rollbacks", "20270121000100_e5h_medicina_nodes_enade.down.sql")
CHK = os.path.join(RAIZ, "tool", "db", "checkup_medicina_enade.sql")
UUID = re.compile(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}")


def ler(p):
    with open(p, encoding="utf-8") as f: return f.read()


class MigracaoEnadeMedicina(unittest.TestCase):
    def ids(self):
        with open(os.path.join(RAIZ, "tool", "content", "curriculum", "topicos_servidor.json"), encoding="utf-8") as f:
            return {n["id"] for n in json.load(f)["disciplinas"]["medicina"]["nos"]}

    def test_ids_da_migration_e_do_rollback_sao_os_8_nos_lidos(self):
        self.assertEqual(len(self.ids()), 8)
        self.assertEqual(set(UUID.findall(ler(MIG))), self.ids()); self.assertEqual(set(UUID.findall(ler(DOWN))), self.ids())

    def test_migration_so_insere_vinculo_idempotente(self):
        s = re.sub(r"--[^\n]*", "", ler(MIG)).lower()
        self.assertIn("insert into catalog_node_categories", s); self.assertIn("on conflict (catalog_node_id, category) do nothing", s)
        self.assertIn("'enade'", s); self.assertTrue(s.strip().startswith("begin;") and s.strip().endswith("commit;"))
        for proibido in ("drop ", "delete ", "update ", "alter ", "truncate", "create "): self.assertNotIn(proibido, s)

    def test_rollback_remove_so_enade_dos_8_nos(self):
        s = re.sub(r"--[^\n]*", "", ler(DOWN)).lower()
        self.assertIn("delete from catalog_node_categories", s); self.assertIn("category = 'enade'", s)
        for proibido in ("drop ", "truncate", "update ", "catalog_nodes where", "delete from catalog_nodes"): self.assertNotIn(proibido, s)

    def test_checkup_somente_leitura(self):
        s = re.sub(r"--[^\n]*", "", ler(CHK)).lower()
        self.assertTrue(s.count("select") >= 2)
        for proibido in ("insert ", "update ", "delete ", "drop ", "alter ", "create ", "truncate"): self.assertNotIn(proibido, s)

    def test_versao_da_migration_e_posterior_a_ultima_existente(self):
        nomes = sorted(n for n in os.listdir(os.path.join(RAIZ, "supabase", "migrations")) if n.endswith(".sql"))
        self.assertEqual(nomes[-1], "20270121000100_e5h_medicina_nodes_enade.sql")


class PilotoIsolado(unittest.TestCase):
    LOTE = os.path.join(RAIZ, "tool", "content", "batches", "lote-9010")

    def estado(self):
        with open(os.path.join(self.LOTE, "estado", "questoes.jsonl"), encoding="utf-8") as f: return [json.loads(l) for l in f if l.strip()]

    def test_5_questoes_enade_nenhuma_servivel(self):
        qs = self.estado(); self.assertEqual(len(qs), 5)
        for q in qs:
            self.assertEqual(q["categorias"], ["enade"]); self.assertEqual(q["materia"], "medicina"); self.assertIn(len(q["alternativas"]), (4, 5))
            self.assertNotEqual(q["estado"], "publicavel")  # saúde: só uma revisão humana libera
            self.assertIn(q["estado"], ("revisao_especializada_pendente", "rejeitada"))
        self.assertGreaterEqual(sum(q["estado"] == "revisao_especializada_pendente" for q in qs), 1)

    def test_piloto_sem_custo_de_api_e_fila_real_intacta(self):
        with open(os.path.join(AQUI, "orq_e5h", "uso_assinatura.jsonl"), encoding="utf-8") as f: usos = [json.loads(l) for l in f if l.strip()]
        self.assertEqual({u["agente"] for u in usos}, {"aura-conteudo", "valida-gabaritos", "revisor-enade"})
        self.assertLessEqual(sum(u["custo_usd"] for u in usos), 1.5)
        with open(os.path.join(AQUI, "orq", "fila.json"), encoding="utf-8") as f: ids = {t["id"] for t in json.load(f)["tarefas"]}
        self.assertFalse(any(i.startswith("9010-") for i in ids))


if __name__ == "__main__": unittest.main()
