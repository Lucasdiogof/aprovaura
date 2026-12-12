"""Monta o ZIP de entrega ao ChatGPT/sessoes Work e o autoverifica extraindo numa pasta nova e rodando o validador a partir dele.
Uso: python montar_zip.py [--saida C:/dev/aura-releases/pacote-conteudo/aprovaura_pacote_conteudo.zip]
Conteudo: contratos (schemas, README, exemplos, validate_batch.py + dados/ para rodar SEM o repositorio), inventario e lotes, pacote
complementar (textos originais, conflitos de source_id, pares de duplicidade). Sem credenciais nem dados de usuarios (varredura de padroes)."""
import argparse, json, os, re, shutil, subprocess, sys, tempfile, zipfile
HERE = os.path.dirname(os.path.abspath(__file__))
L = os.path.dirname(HERE)
C = os.path.join(L, "contratos")
REPO = os.path.abspath(os.path.join(L, "..", "..", ".."))
SEGREDO = re.compile(rb"sbp_[A-Za-z0-9]{10,}|eyJ[A-Za-z0-9_-]{20,}\.|postgres(ql)?://[^\s\"']+:[^\s\"'@]+@|-----BEGIN [A-Z ]*PRIVATE KEY|sk-[A-Za-z0-9]{20,}")


def existentes_fichas():
    """Fichas canonicas (texto completo) no formato de seed que validate_batch.carrega_existentes le."""
    out = []
    for ln in open(os.path.join(HERE, "out", "complementar", "fichas_existentes.jsonl"), encoding="utf-8"):
        f = json.loads(ln)["ficha"]
        out.append({k: f.get(k) for k in ("source_id", "slug", "subject", "kind", "title", "body_md", "catalog_node_id", "review_state")})
    return out


def arquivos():
    f = []
    for n in sorted(os.listdir(C)):
        if n.startswith("schema_") or n in ("README_CONTRATOS.md", "LACUNAS_IMPORTADOR.md", "validate_batch.py", "batch_to_seed.py"):
            f.append((os.path.join(C, n), "contratos/" + n))
    for sub in ("exemplos",):
        for d, _, fs in os.walk(os.path.join(C, sub)):
            for n in sorted(fs):
                f.append((os.path.join(d, n), "contratos/" + os.path.relpath(os.path.join(d, n), C).replace("\\", "/")))
    for n in ("catalogo_teste.json", "existentes_fichas_teste.json", "existentes_trilhas_teste.json", "existentes_flashcards_teste.json"):
        f.append((os.path.join(C, "fixtures", n), "contratos/fixtures/" + n))
    for n in sorted(os.listdir(os.path.join(C, "fixtures", "validas"))):
        f.append((os.path.join(C, "fixtures", "validas", n), "contratos/fixtures/validas/" + n))
    w = os.path.join(HERE, "out")
    for d, _, fs in os.walk(os.path.join(w, "work")):
        for n in sorted(fs):
            f.append((os.path.join(d, n), "pacote/" + os.path.relpath(os.path.join(d, n), w).replace("\\", "/")))
    for d, _, fs in os.walk(os.path.join(w, "complementar")):
        for n in sorted(fs):
            f.append((os.path.join(d, n), "pacote/" + os.path.relpath(os.path.join(d, n), w).replace("\\", "/")))
    f += [(os.path.join(w, "INVENTARIO.md"), "pacote/INVENTARIO.md"), (os.path.join(HERE, "README_PACOTE.md"), "pacote/README_PACOTE.md"),
          (os.path.join(HERE, "out", "catalogo_snapshot.json"), "contratos/dados/catalogo_snapshot.json"),
          (os.path.join(REPO, "docs", "learning", "plataforma", "ENTREGAS_PARA_O_CHATGPT.md"), "LEIA-ME_ENTREGAS.md")]
    return f


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--saida", default="C:/dev/aura-releases/pacote-conteudo/aprovaura_pacote_conteudo.zip")
    a = ap.parse_args()
    os.makedirs(os.path.dirname(a.saida), exist_ok=True)
    extra = {"contratos/dados/existentes_fichas.json": json.dumps(existentes_fichas(), ensure_ascii=False).encode("utf-8"),
             "contratos/dados/existentes_trilhas.json": open(os.path.join(L, "trails", "out", "tracks_seed.json"), "rb").read()}
    n = 0
    with zipfile.ZipFile(a.saida, "w", zipfile.ZIP_DEFLATED) as z:
        for src, dst in arquivos():
            b = open(src, "rb").read()
            if SEGREDO.search(b):
                sys.exit(f"padrao de segredo em {src}: abortado")
            z.writestr(dst, b); n += 1
        for dst, b in extra.items():
            if SEGREDO.search(b):
                sys.exit(f"padrao de segredo em {dst}: abortado")
            z.writestr(dst, b); n += 1
    print(n, "arquivos;", os.path.getsize(a.saida) // 1024, "KB ->", a.saida)
    # autoverificacao: extrai numa pasta NOVA e roda so com o que veio no ZIP
    d = tempfile.mkdtemp(prefix="pacote_zip_")
    with zipfile.ZipFile(a.saida) as z:
        z.extractall(d)
    v = os.path.join(d, "contratos", "validate_batch.py")
    def run(*args):
        r = subprocess.run([sys.executable, "-I", v, *args, "--relatorio-dir", os.path.join(d, "rel")], capture_output=True, text=True, encoding="utf-8", cwd=d)
        return r.returncode, r.stdout + r.stderr
    rc, out = run(os.path.join(d, "contratos", "fixtures", "validas", "lote_completo.json"),
                  "--catalogo", os.path.join(d, "contratos", "fixtures", "catalogo_teste.json"),
                  "--existentes", os.path.join(d, "contratos", "fixtures", "existentes_fichas_teste.json"))
    assert rc == 0, "lote valido do pacote nao passa:\n" + out[-600:]
    # duplicidade contra os DADOS REAIS do pacote (catalogo + existentes padrao): copia de uma ficha existente com id novo
    ex = json.load(open(os.path.join(d, "contratos", "dados", "existentes_fichas.json"), encoding="utf-8"))[0]
    lote = {"contract_version": "1.1.0", "batch_id": "ZIP-SMOKE", "frente": "teoria", "produced_by": "smoke", "produced_at": "2026-12-12T00:00:00Z",
            "records": [{"record_type": "ficha", "source_id": "N7-smoke-0001", "slug": "smoke-duplicada", "subject": ex["subject"], "kind": ex["kind"] or "ficha",
                         "level": "fundamental", "title": ex["title"], "body_md": ex["body_md"], "locale": "pt-BR", "categories": ["enem"],
                         "references": [{"source": "Fonte de teste", "citation": "cap. 1", "url": "https://example.org/x"}], "read_minutes": 5,
                         "catalog_node_id": ex["catalog_node_id"], "review_state": "revisada_ia", "requires_human_review": True}]}
    f = os.path.join(d, "smoke.json"); json.dump(lote, open(f, "w", encoding="utf-8"), ensure_ascii=False)
    rc, out = run(f)
    rel = json.load(open(os.path.join(d, "rel", "relatorio_validacao.json"), encoding="utf-8"))
    assert "CONTEUDO_DUPLICADO_EXISTENTE" in rel["por_codigo"] and "NO_INEXISTENTE" not in rel["por_codigo"], rel["por_codigo"]
    print("autoverificacao OK: validador roda sozinho a partir do ZIP; detecta duplicidade contra os existentes e conhece o catalogo real")
    shutil.rmtree(d, ignore_errors=True)


if __name__ == "__main__":
    main()
