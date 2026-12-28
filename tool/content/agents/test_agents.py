"""python -m unittest discover -s tool/content/agents  — garante 1 agente por matéria, frontmatter válido e especialização própria."""
import json, os, re, unittest
D = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(D, "..", "..", ".."))
AG = os.path.join(ROOT, ".claude", "agents")
cur = json.load(open(os.path.join(D, "..", "curriculum", "curriculum.json"), encoding="utf-8"))
SLUGS = list(cur["existentes"]) + [m["slug"] for m in cur["novas"] if not m["decisao"].startswith("agrupar")]  # incluir + adiar; agrupar = associação explícita (auditoria_agentes)
TRANSV = ["coordenador-pedagogico", "revisor-enem", "revisor-vestibulares", "revisor-concursos", "valida-gabaritos",
          "revisor-pedagogico", "auditor-duplicidades", "auditor-fontes-licencas", "auditor-legislacao", "gestor-acervo"]

import sys; sys.path.insert(0, D)
import auditoria_agentes as AA

class Agentes(unittest.TestCase):
    def test_nenhuma_materia_sem_especialista(self):
        """Currículo, lotes, legado, famílias geradoras, app e planos: toda matéria tem agente (próprio ou agrupar:<slug>)."""
        self.assertEqual(AA.problemas(), [])
    def test_especialista_exclusivo_e_totais(self):
        m, falta, f, tem = AA.mapa()
        self.assertTrue(all(v == f"esp-{k}" or (v == "aura-conteudo" and k in AA.CATALOGO and k not in tem) for k, v in m.items() if k not in AA.AGRUPAMENTOS_AUTORIZADOS), "matéria agrupada sem autorização")
        self.assertGreaterEqual(len(tem), 78); self.assertGreaterEqual(len(os.listdir(AG)), AA.TOTAL_MIN)
    def test_contexto_reduzido(self):
        for f in os.listdir(AG): self.assertLessEqual(os.path.getsize(os.path.join(AG, f)), 9000, f)
    def test_um_agente_por_materia(self):
        for s in SLUGS: self.assertTrue(os.path.exists(os.path.join(AG, f"esp-{s}.md")), f"falta esp-{s}")
    def test_sem_agentes_orfaos(self):
        esperados = {f"esp-{s}.md" for s in SLUGS} | {f"{t}.md" for t in TRANSV} | {f for f in os.listdir(AG) if f.startswith("aura-") or f == "revisor-enade.md"}  # agentes do plano docs/AGENTES_POR_FUNCIONALIDADE.md
        self.assertEqual(set(os.listdir(AG)) - esperados, set())
    def test_frontmatter_e_isolamento(self):
        for f in os.listdir(AG):
            t = open(os.path.join(AG, f), encoding="utf-8").read()
            m = re.match(r"---\nname: (.+)\ndescription: (.+)\ntools: (.+)\n---\n", t)
            self.assertTrue(m, f); self.assertEqual(m.group(1), f[:-3])
            self.assertNotIn("mcp__", m.group(3), f"{f}: sem MCP (banco/credenciais)")
            if f != "coordenador-pedagogico.md": self.assertNotIn("Agent", m.group(3), f"{f}: só o coordenador aciona agentes")
    def test_especializacao_nao_generica(self):
        corpos = {}
        for s in SLUGS:
            t = open(os.path.join(AG, f"esp-{s}.md"), encoding="utf-8").read()
            corpos[s] = t.split("## Seu conhecimento específico")[1].split("## O que você faz")[0]
        self.assertEqual(len(set(corpos.values())), len(SLUGS), "há agentes com especialização idêntica")
    def test_disciplinas_cobrem_o_catalogo(self):
        """120 disciplinas do catálogo F14 em disciplinas.json, com categorias válidas (inclui enade) e módulo de validação conhecido."""
        import re, sys; sys.path.insert(0, D)
        from especializacoes import MOD, ESPEC
        mig = open(os.path.join(ROOT, "supabase", "migrations", "20270120000200_f14_catalog_subjects.sql"), encoding="utf-8").read()
        cat = set(re.findall(r"\('([a-z0-9_]+)', '[a-z0-9_]+', '[^']*', '#[0-9A-Fa-f]{6}', \d+\)", mig))
        dis = json.load(open(os.path.join(D, "..", "curriculum", "disciplinas.json"), encoding="utf-8"))["disciplinas"]
        self.assertEqual(len(cat), 120); self.assertEqual(set(dis), cat)
        self.assertTrue(set(ESPEC) <= set(dis), "esp-* fora do catálogo")
        for k, v in dis.items():
            self.assertTrue(v["categorias"] and set(v["categorias"]) <= {"enem", "vestibular", "concurso", "enade"}, k)
            self.assertIn(v["modulo_validacao"], MOD, k); self.assertTrue(v["cuidados"].strip(), k)
        self.assertGreater(sum("enade" in v["categorias"] for v in dis.values()), 0)
    def test_ctx_120_e_categoria(self):
        import subprocess, sys
        env = {**os.environ, "PYTHONIOENCODING": "utf-8"}
        for s, c, rc in (("medicina", "enade", 0), ("turismo", "concurso", 0), ("dir_penal", "enade", 0), ("medicina", "enem", 1), ("medicina", "xx", 1)):
            r = subprocess.run([sys.executable, os.path.join(D, "ctx.py"), s, "--categoria", c], capture_output=True, text=True, encoding="utf-8", env=env)
            self.assertEqual(r.returncode, rc, f"{s} {c}: {r.stderr[-200:]}")
    def test_agentes_aura_e_roteamento(self):
        """9 agentes funcionais + aura-conteudo + revisor-enade; acesso/pagamentos sem Edit/Write; CLAUDE.md roteia todos; caminhos citados existem."""
        import glob
        funcionais = ["aura-nucleo", "aura-conta", "aura-acesso-pagamentos", "aura-estudo", "aura-aprendizagem", "aura-redacao", "aura-aurudo", "aura-portal", "aura-release-web"]
        claude = open(os.path.join(ROOT, "CLAUDE.md"), encoding="utf-8").read()
        for n in funcionais + ["aura-conteudo", "revisor-enade"]:
            t = open(os.path.join(AG, n + ".md"), encoding="utf-8").read()
            m = re.match(r"---\nname: (.+)\ndescription: (.+)\ntools: (.+)\n---\n", t)
            self.assertTrue(m and m.group(2).startswith(("Escopo: ", "Revisor")) , n)
            self.assertIn(f"`{n}`", claude, f"CLAUDE.md não roteia {n}")
            ferr = {x.strip() for x in m.group(3).split(",")}
            if n == "aura-acesso-pagamentos": self.assertFalse(ferr & {"Edit", "Write", "NotebookEdit"}, "acesso/pagamentos deve ser somente leitura")
            for tok in re.findall(r"`([^`\s]+)`", t if n.startswith("aura-") else "") + (re.findall(r"`([^`\s]+)`", claude) if n == "aura-nucleo" else []):
                self.check_caminho(tok)
        for cat in ("enem", "vestibular", "concurso", "enade"):
            self.assertTrue(os.path.exists(os.path.join(ROOT, "docs", "content", "categorias", cat + ".md")), cat)
    def test_tabela_do_claude_md(self):
        """Toda pasta e todo agente da tabela pasta -> agente do CLAUDE.md existem (pastas relativas resolvem pelo prefixo da linha)."""
        import glob
        claude = open(os.path.join(ROOT, "CLAUDE.md"), encoding="utf-8").read()
        linhas = [l for l in claude.split("## Roteamento")[1].split("Conteúdo:")[0].splitlines() if l.startswith("| ") and not l.startswith(("| Pasta", "|---"))]
        self.assertGreaterEqual(len(linhas), 11)
        globais = {"supabase-postgres-engineer"}
        for l in linhas:
            pastas, agente = [c.strip() for c in l.strip("|").split("|", 1)]
            prefixo = ""
            for tok in re.findall(r"`([^`]+)`", pastas):
                for alvo in ([tok] if not prefixo or glob.glob(os.path.join(ROOT, tok)) else [tok, prefixo + tok]):
                    if glob.glob(os.path.join(ROOT, alvo.rstrip("/"))): break
                else: self.fail(f"pasta inexistente na tabela do CLAUDE.md: {tok}")
                if "/" in tok.rstrip("/") and glob.glob(os.path.join(ROOT, tok.rstrip("/"))) : prefixo = tok.rstrip("/").rsplit("/", 1)[0] + "/"
            for ag in re.findall(r"`([^`]+)`", agente):
                self.assertTrue(os.path.exists(os.path.join(AG, ag + ".md")) or ag in globais, f"agente inexistente: {ag}")
    def check_caminho(self, tok):
        import glob
        if not re.search(r"/|\.(py|md|json|sql|dart|ts|mjs|toml|yml|sh)$", tok) or any(c in tok for c in "<$|") or tok.startswith(("--", "http", "python", "x-aura")): return
        b = re.match(r"(.*)\{([^}]*)\}(.*)", tok)
        alts = [b.group(1) + x + b.group(3) for x in b.group(2).split(",")] if b else [tok]
        roots = ["", "lib/features/", "supabase/functions/", "supabase/functions/_shared/", "supabase/migrations/", "supabase/tests/local/", "tool/db/", "lib/", "test/features/", "tool/qa/", "docs/", "docs/content/", ".github/workflows/", "lib/features/portal/"]
        for a in alts:
            a = a.rstrip("/")
            self.assertTrue(any(glob.glob(os.path.join(ROOT, r + a)) for r in roots), f"caminho inexistente: {tok}")
    def test_ctx_funciona(self):
        import subprocess, sys
        for s in ("matematica", "dir_penal", "redes"):
            r = subprocess.run([sys.executable, os.path.join(D, "ctx.py"), s], capture_output=True, text=True, encoding="utf-8", env={**os.environ, "PYTHONIOENCODING": "utf-8"})
            self.assertEqual(r.returncode, 0, r.stderr)

if __name__ == "__main__": unittest.main()
