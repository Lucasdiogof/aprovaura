#!/usr/bin/env python3
"""Gera README_CONTRATOS.md a partir de schema_*.json, exemplos/ e validate_batch.CODIGOS. Deterministico (sem data).
  python gerar_docs_contratos.py        # reescreve README_CONTRATOS.md"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import validate_batch as vb  # noqa: E402


def sch(n):
    return json.load(open(os.path.join(HERE, n), encoding="utf-8"))


def tipo(p):
    if "$ref" in p:
        return "objeto (" + p["$ref"] + ")"
    t = p.get("type", "")
    t = " ou ".join(t) if isinstance(t, list) else t
    if "enum" in p:
        return "enum: " + ", ".join(f"`{x}`" for x in p["enum"])
    if "const" in p:
        return f"constante `{json.dumps(p['const'], ensure_ascii=False)}`"
    if t == "array":
        it = p.get("items", {})
        return f"lista de {tipo(it) if it else 'itens'}" + (f" (min {p['minItems']})" if "minItems" in p else "")
    return t or "objeto"


def limites(p):
    o = []
    for k, n in (("minLength", "min"), ("maxLength", "max"), ("minimum", "min"), ("maximum", "max")):
        if k in p:
            o.append(f"{n} {p[k]}")
    if "pattern" in p:
        o.append("padrão `" + p["pattern"].replace("|", "\\|") + "`")
    if p.get("uniqueItems"):
        o.append("sem repetição")
    if "x-codigo" in p:
        o.append(f"erro → `{p['x-codigo']}`")
    return "; ".join(o)


def tabela(s):
    req = set(s.get("required", []))
    ls = ["| Campo | Obrig. | Tipo | Limites / código | Descrição |", "|---|---|---|---|---|"]
    for k, p in s["properties"].items():
        d = p.get("description", "").replace("|", "\\|").replace("\n", " ")
        if "x-since" in p:
            d += f" *(since {p['x-since']})*"
        ls.append(f"| `{k}` | {'sim' if k in req else 'não'} | {tipo(p)} | {limites(p)} | {d} |")
    return "\n".join(ls)


def exemplo(n):
    return "```json\n" + open(os.path.join(HERE, "exemplos", n), encoding="utf-8").read().rstrip() + "\n```"


SECOES = {
    "schema_ficha_teorica.json": ("Ficha teórica", "ficha", """- **Identificadores:** `source_id` = `<PREFIXO>-<materia>-<nnnn>` (ex. `N7-matematica-0001`), único no lote e no conteúdo existente, **nunca mudar** depois de importado; `slug` único (`[a-z0-9-]`); `catalog_node_id` = UUID real do catálogo (`pacote/out/catalogo_snapshot.json`), e `subject` deve ser a matéria do nó.
- **Estados editoriais:** só `rascunho` e `revisada_ia`, com `requires_human_review` booleano obrigatório. `aprovada`, `revisao_humana_pendente`, `published=true`, `reviewed_by_human=true` e `human_reviewed_at` preenchido são **proibidos** (`ESTADO_PROIBIDO`): só o fluxo humano existente (`admin_set_theory_review`) os define. `expires_at` preenchido (normativa) exige `requires_human_review=true`.
- **Relacionamentos:** ficha → nó do catálogo (`catalog_node_id`); ficha → traduções (registros `traducao` com `target_type=ficha`, `target_id=source_id`); ficha ← etapas (`sheet_source_ids`) e ← flashcards (`source_sheet_id`).
- **Restrições:** Markdown restrito (só `##`/`###`, listas, tabelas, https); LaTeX balanceado; sem HTML, placeholders, notas internas, ids/arquivos de trabalho, marcadores de IA nem as palavras de processo que `import_theory.py` recusa (`ficha`, `rascunho`, `webfetch`, ...); 1+ referência, com `url` https quando `type` é legislação/norma/site oficial/artigo. `version` (extensão) serve só para detectar traduções desatualizadas; o banco calcula `content_version` sozinho."""),
    "schema_traducao.json": ("Tradução", "traducao", """- **Chave:** (`target_type`, `target_id`, `locale`) única no lote. `target_id`: ficha = `source_id`; trilha = `slug`; etapa = `<slug>#<posição>`; flashcard = `id`.
- **Obrigatórios por alvo:** ficha `title`+`body_md`; trilha `title`+`description`+`objectives` (mesmo número do original); etapa `title`+`objective`; flashcard `front_md`+`back_md`. Faltando → `TRAD_INCOMPLETA`.
- **Paridade com o original:** mesmo número de fórmulas `$..$`, de blocos de código e de cabeçalhos `##/###` (ficha e flashcard). `source_version` deve igualar a `version` da fonte (`TRAD_VERSAO_DESATUALIZADA`). EN usa ponto decimal, ES vírgula (D5), conferência editorial humana.
- **Relacionamentos:** a fonte precisa estar no lote (ou, com aviso `TRAD_FONTE_FORA_DO_LOTE`, no conteúdo existente; o importador atual não faz upsert avulso de tradução).
- **Estados:** mesmos limites da ficha (`review_state` só `rascunho|revisada_ia`; `published`/`reviewed_by_human` proibidos). Traduções de flashcard também podem vir embutidas em `flashcard.translations`."""),
    "schema_trilha.json": ("Trilha (com etapas)", "trilha", """- **Identificadores:** `slug` único. A **posição** identifica a etapa (1..n contíguas): manter a posição preserva ids e progresso dos alunos. Ficha da etapa por `source_id` (nunca slug), nó por UUID do catálogo.
- **Estados:** `status` só `rascunho|revisada_ia`; `published=false`; `requires_human_review` obrigatório. Publicar é ato admin (regra D3: etapa `mixed` precisa de ficha aprovada e publicada).
- **Kinds:** `theory|practice|mixed|review|assessment|mock` (1.0); `flashcards` e `error_review` são **since 1.1** e o banco atual recusa (check de `learning_track_steps.kind`): o adaptador os separa em `tracks_extensao_sem_destino.json`.
- **Restrições:** ≥ 1 etapa; posições 1..n sem repetição; pré-requisito = posição **anterior** existente, sem ciclo; `mixed|practice|theory` com ≥ 1 nó existente; `practice_target` 0..100; `est_minutes` ≥ 0; `config.positions`/`review_of_positions` apontam para posições anteriores; fichas citadas existem (aviso se fora dos nós da etapa); `mixed` sem ficha gera aviso.
- **Extensões since 1.1 (opcionais):** `sheet_ids[]` (alias de `sheet_source_ids`, convertido pelo adaptador), `flashcard_ids[]` (sem destino no banco) e os kinds acima; usar com `contract_version` < 1.1.0 → `EXTENSAO_REQUER_1_1`. `practice_target`, `practice_difficulty`, `est_minutes`, `prerequisite_positions`, `node_ids`, `sheet_source_ids` **já existem** no importador atual (1.0)."""),
    "schema_flashcard.json": ("Flashcard (novo)", "flashcard", """- **Identificador:** `FC-<subject>-<node8>-<nnnn>` com `node8` = 8 primeiros hex do `catalog_node_id` e `subject` = matéria do nó (`FLASHCARD_ID_DIVERGENTE`); único no lote e no existente.
- **Estados:** como a ficha (`rascunho|revisada_ia`; `published=false`).
- **Relacionamentos:** flashcard → nó (obrigatório, mesmo UUID do catálogo); → ficha de origem (`source_sheet_id`, opcional; precisa existir; aviso se em outro ramo do catálogo); ← etapas (`flashcard_ids`, since 1.1).
- **Restrições:** `front_md` ≤ 600 e `back_md` ≤ 2000 caracteres; Markdown restrito **sem cabeçalhos**; LaTeX balanceado; frente+verso repetidos = `CONTEUDO_DUPLICADO_LOTE`; traduções embutidas en/es com frente e verso, mesma contagem de fórmulas.
- **Destino:** as tabelas de flashcards **ainda não existem**: o adaptador só gera `flashcards_seed.json` validado, marcado "sem destino de banco ainda"."""),
    "schema_referencia.json": ("Referência", "referencia", """- Objeto usado em `references[]` (ficha, flashcard); não é registro avulso. `source`+`citation` obrigatórios; `url` https obrigatória para `type` = `legislacao|norma_oficial|site_oficial|artigo` (`REF_URL_AUSENTE`), opcional para livro/curricular/outro. O importador grava só `source`, `citation`, `url`; `type`/`verified`/`verificacao` são extensões do contrato (ainda sem coluna).
- `verified` não substitui revisão humana: a ficha nunca vira `aprovada` pelo lote."""),
}


def main():
    env = sch("schema_envelope_lote.json")
    L = ["# Contratos de importação de lotes (v1.1.0)", "",
         "> **Gerado** por `python gerar_docs_contratos.py` a partir de `schema_*.json`, `exemplos/` e `validate_batch.CODIGOS`. Não editar à mão.", "",
         "Contratos versionados dos lotes de conteúdo educacional (fichas, traduções, trilhas, flashcards) produzidos por IA externa. Reaproveitam o importador existente "
         "(`import_theory.py` / `apply_to_db.py`): `validate_batch.py` valida, `batch_to_seed.py` converte para o seed que o importador já consome. Nada aqui grava no banco.", "",
         "## Fluxo", "", "```", "lote .json/.jsonl --> validate_batch.py --(0 erros)--> batch_to_seed.py --> fichas_seed.json + tracks_seed.json --> apply_to_db.py (dry-run, depois --apply autorizado)", "```", "",
         "```powershell", "cd tool/content/learning/contratos",
         "python validate_batch.py <arquivo|pasta>... [--catalogo ...] [--existentes seed.json] [--relatorio-dir DIR|-] [--permitir-exemplos] [--permitir-atualizacao]",
         "python batch_to_seed.py <arquivo|pasta>... --saida DIR", "python test_validate_batch.py", "python gerar_fixtures.py; python gerar_docs_contratos.py", "```", "",
         "## Formato do envelope e dos arquivos", "", f"{env['description']}", "", "- Codificação **UTF-8**; JSON (`.json`) ou JSONL (`.jsonl`). Registros ficam em `records[]`, cada um com `record_type` ∈ `ficha|traducao|trilha|flashcard`.",
         "- JSONL: 1ª linha = cabeçalho do envelope (sem `record_type`), demais linhas = um registro.", "", tabela(env), "",
         "## Estados editoriais", "", "Em lotes novos: `rascunho` ou `revisada_ia` + `requires_human_review` (booleano). **Proibidos** (erro `ESTADO_PROIBIDO`): `aprovada`, `revisao_humana_pendente`, `aposentada`, `published=true`, "
         "`reviewed_by_human=true`, `human_reviewed_at` preenchido, trilha `publicada`. O importador nunca publica nem aprova; só o admin humano (`admin_set_theory_review`, `admin_set_learning_track_status`).", "",
         "## Política de versionamento (semver)", "",
         "- `contract_version` = `MAJOR.MINOR.PATCH` obrigatório no envelope. Este validador suporta `1.0.x` e `1.1.x`.",
         "- **PATCH**: correção de texto/documentação/regra de aviso; sem efeito em lotes válidos.", "- **MINOR** (compatível): campo/valor opcional novo. Lotes 1.0 continuam válidos; recursos novos só valem se o lote declarar a versão (`EXTENSAO_REQUER_1_1`). "
         "1.1: kinds `flashcards`/`error_review`, `sheet_ids[]`, `flashcard_ids[]`.", "- **MAJOR** (quebra): remover/renomear campo, tornar opcional em obrigatório, mudar padrão de id, mudar semântica de estado. Lote de MAJOR diferente é recusado (`CONTRATO_VERSAO_INCOMPATIVEL`). "
         "Mudança de contrato exige atualizar schemas, fixtures, este documento e `LACUNAS_IMPORTADOR.md`.", "- Ids estáveis (`source_id`, `slug`, `id` de flashcard, posição da etapa) **nunca** mudam entre versões do conteúdo; o conteúdo muda subindo `version`.", ""]
    for f, (nome, rt, texto) in SECOES.items():
        s = sch(f)
        L += [f"## {nome} (`{f}`)", "", s["description"], "", texto, "", tabela(s), ""]
        if f == "schema_trilha.json":
            L += ["Campos de cada etapa (`steps[]`):", "", tabela(s["properties"]["steps"]["items"]), ""]
        if f == "schema_flashcard.json":
            L += ["Item de `translations.en|es`:", "", tabela(s["properties"]["translations"]["properties"]["en"]), ""]
        ex = {"schema_ficha_teorica.json": "exemplo_ficha.json", "schema_traducao.json": "exemplo_traducao.json", "schema_trilha.json": "exemplo_trilha.json",
              "schema_flashcard.json": "exemplo_flashcard.json", "schema_referencia.json": "exemplo_referencia.fragmento"}[f]
        L += [f"Exemplo mínimo válido (`exemplos/{ex}`; todos têm `EXEMPLO_SINTETICO` e são recusados sem `--permitir-exemplos`):", "", exemplo(ex), ""]
    L += ["## Códigos de validação", "", "Cada problema traz `arquivo`, `registro` (id ou `#índice`), `campo` (json-path), `codigo`, `severidade` e `motivo`. Exit code 0 só sem erros; avisos não reprovam.", "",
          "| Código | Severidade | Significado |", "|---|---|---|"]
    L += [f"| `{k}` | {v[0]} | {v[1]} |" for k, v in sorted(vb.CODIGOS.items())]
    L += ["", "Os schemas anotam `x-codigo` (código emitido quando o nó falha) e `x-codigo-ausente` (campo obrigatório ausente); sem anotação valem os códigos genéricos (`CAMPO_OBRIGATORIO_AUSENTE`, `TIPO_INVALIDO`, `VALOR_FORA_DO_ENUM`, `FORMATO_INVALIDO`, `LIMITE_VIOLADO`, `CAMPO_DESCONHECIDO`, `ITEM_DUPLICADO`).", ""]
    with open(os.path.join(HERE, "README_CONTRATOS.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")
    print("README_CONTRATOS.md gerado")


if __name__ == "__main__":
    main()
