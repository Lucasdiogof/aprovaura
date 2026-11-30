"""Rodada 2 de defeitos de conteúdo (pt): planos no formato editorial_aplicar (aplicar com defeitos2_aplicar.py).
Só lê o backup JSONL de defeitos2_backup.py; grava o plano em <dir>.
  python defeitos2_r2.py explicacoes <dir_backup>   explicações que citam alternativas por posição (quebram com embaralhamento) ou com símbolo indefinido
  python defeitos2_r2.py alternativas <dir_backup>  alternativas truncadas/corrompidas (lista conferida uma a uma)
  python defeitos2_r2.py aposentar_plano <dir_backup>            quase duplicadas (grupos conferidos) + famílias paramétricas acima do teto
  python defeitos2_r2.py aposentar_aplicar <dir_backup> <lote>   review_state='aposentada' com log; reverter: aposentar_reverter <lote>
  python defeitos2_r2.py traducoes_plano <dir_backup>            en/es das questões alteradas pelos lotes defeitos2_* (aplicar com editorial_aplicar.aplicar_lote)
Cada correção é (prefixo do id, trecho antigo, trecho novo): o trecho antigo tem de existir exatamente uma vez, senão aborta."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from defeitos2_plano import carregar, item

# Explicação: referência posicional ("a primeira alternativa", "o segundo título") trocada pelo conteúdo da alternativa.
EXPLICACOES = [
    ("4d5cc301", "ΔHf(CH₄) = [ΔH(A) + 2 x ΔH(H₂)] - ΔH(comb. CH₄)", "ΔHf(CH₄) = [ΔH(CO₂) + 2 × ΔH(H₂O)] − ΔH(comb. CH₄)"),
    ("05acf654", "como diz a primeira alternativa", "como diz a opção que fala em retirada de um estímulo aversivo"),
    ("1001d722", "A primeira alternativa traz os patamares e o prazo do plano anterior (7% no quinto ano), a terceira inverte os percentuais e a quarta antecipa o prazo de 7,5% para o quinto ano.",
     "A opção de 7% no quinto ano traz os patamares e o prazo do plano anterior, a que começa por 10% no sétimo ano inverte os percentuais e a de 7,5% no quinto ano antecipa o prazo."),
    ("18172e67", "a terceira alternativa inverte os papéis", "a opção que exige só autorização legislativa para a autarquia e lei específica criando a empresa pública inverte os papéis"),
    ("27f65714", "A primeira alternativa errada inverte os fundamentos", "A opção que fala em anular por conveniência e revogar por ilegalidade inverte os fundamentos"),
    ("4b7ef274", "A segunda alternativa inverte as posições; a terceira atribui a Piaget e a Vygotsky teses que não defendem; a quarta iguala teorias que divergem.",
     "A opção que vê em Piaget a fala egocêntrica como organizadora do pensamento inverte as posições; a que diz que, para Piaget, a linguagem origina o pensamento e, para Vygotsky, decorre da maturação atribui a ambos teses que não defendem; a que trata a linguagem como mero produto do pensamento para os dois iguala teorias que divergem."),
    ("4bccab45", "ao contrário do que diz a última alternativa", "ao contrário do que diz a opção que deixa o teste para depois da codificação"),
    ("4f30d368", "A primeira alternativa troca o pronome por repetição do mesmo substantivo, o que gera monotonia lexical e perde a informação sobre o futuro; a que mantém 'ela' preserva a ambiguidade do referente (escola ou educação financeira) e acrescenta 'hoje'; a última introduz conectivos de oposição e conclusão que contradizem o sentido original.",
     "A opção que repete 'Educação financeira' troca o pronome por repetição do mesmo substantivo, o que gera monotonia lexical e perde a informação sobre o futuro; a que mantém 'ela' preserva a ambiguidade do referente (escola ou educação financeira) e acrescenta 'hoje'; a que usa 'entretanto' e 'portanto' introduz conectivos de oposição e conclusão que contradizem o sentido original."),
    ("5d6fbc95", "(por isso a primeira alternativa, que fala em \"deve\", está errada)", "(por isso a opção que fala em \"deve\" está errada)"),
    ("6809ba22", "A última alternativa descreve o prefixado, não o Selic.", "As opções de rentabilidade definida na compra e de maior oscilação de preço descrevem o prefixado, não o Selic."),
    ("a123a183", "A segunda alternativa omite tributos e riscos e acrescenta itens que não compõem o rol do inciso. A terceira esquece os riscos, que o dispositivo inclui expressamente. A quarta esquece os tributos incidentes, acrescentados pela Lei 12.741/2012. Só a primeira reproduz o rol completo.",
     "A opção que cita prazo de validade e garantia omite tributos e riscos e acrescenta itens que não compõem o rol do inciso. A que exclui os riscos esquece que o dispositivo os inclui expressamente. A que exclui os tributos incidentes esquece que foram acrescentados pela Lei 12.741/2012. Só a que lista tributos incidentes, preço e riscos reproduz o rol completo."),
    ("a508b5b6", "Na primeira opção, a vírgula separa o sujeito do verbo; na segunda, a vírgula separa o sujeito do verbo e isola 'no concurso' sem necessidade; na última, a vírgula quebra a oração adjetiva em 'que, estudaram'.",
     "Em 'Os alunos que estudaram bastante, foram aprovados', a vírgula separa o sujeito do verbo; em 'Os alunos, estudaram bastante e foram aprovados, no concurso', a vírgula separa o sujeito do verbo e isola 'no concurso' sem necessidade; em 'Os alunos que, estudaram bastante', a vírgula quebra a oração adjetiva."),
    ("cfd6e758", "ao contrário do que sugere a terceira alternativa", "ao contrário do que sugere a opção do mandado cumprido a qualquer hora"),
    ("e03bfe89", "A segunda alternativa descreve a litografia, baseada na repulsão entre gordura e água. A terceira, a gravura em metal com ácido, como a água-forte. A quarta, a serigrafia, em que a tinta passa pela tela.",
     "A opção da pedra calcária com crayon gorduroso descreve a litografia, baseada na repulsão entre gordura e água. A da chapa de metal com ácido, a gravura em metal, como a água-forte. A da tela de seda, a serigrafia, em que a tinta passa pela tela."),
    ("ec187d5d", "A primeira alternativa errada descreve o traçado colonial orgânico, oposto ao plano racional modernista. A segunda lembra cidades portuárias de crescimento espontâneo, sem projeto prévio. A terceira confunde com loteamentos privados, enquanto Brasília foi pensada com espaços públicos amplos e áreas verdes.",
     "A malha de ruas irregulares em torno da igreja matriz descreve o traçado colonial orgânico, oposto ao plano racional modernista. Os anéis em volta de um porto lembram cidades portuárias de crescimento espontâneo, sem projeto prévio. Os bairros-jardim ligados a um centro comercial privado confundem com loteamentos privados, enquanto Brasília foi pensada com espaços públicos amplos e áreas verdes."),
    ("fea81261", "A primeira alternativa ignora a noventena; a segunda ignora ambas; a quarta cria prazo de dois exercícios que a Constituição não exige.",
     "A opção de 1º de janeiro de 2027 ignora a noventena; a de dezembro de 2026 ignora ambas; a de 2028 cria prazo de dois exercícios que a Constituição não exige."),
    ("0f697c3c", "o que a primeira combinação oferece", "o que a combinação de tolerância a erros, equipes multidisciplinares e recompensas por resultados oferece"),
    ("5155e1a1", "No último conjunto, o Cl⁻ tem 18 elétrons e não 10.", "No conjunto com Na⁺, Cl⁻ e Mg²⁺, o Cl⁻ tem 18 elétrons e não 10."),
    ("cecd3817", "O primeiro distrator descreve o nível 1 (inicial)", "A dependência do esforço individual de heróis descreve o nível 1 (inicial)"),
    ("cffff9fd", "A última mistura o controle legislativo", "A opção da vertical eleitoral exercida pelo Legislativo mistura o controle legislativo"),
    ("f8e1f825", "Só a primeira combinação ocorre no caso.", "Só a combinação da vaca leiteira corresponde ao caso."),
    ("6a4a2e78", "e o primeiro título traduz isso. O segundo contraria o texto, que diz que os jovens leem; os outros dois falam de durabilidade do suporte e de tiragens",
     "e o título 'Leitura em telas: mais frequente, porém mais curta' traduz isso. 'Jovens deixaram de ler porque abandonaram os livros' contraria o texto, que diz que os jovens leem; os outros dois falam de tiragens e de durabilidade do suporte"),
]

# Alternativas: (prefixo, índice da alternativa, antigo, novo)
ALTERNATIVAS = [
    ("e5a46308", 3, "Mato Grosso e Para", "Mato Grosso e Pará"),
]

def _acha(Q, pref):
    c = [q for q in Q if q["id"].startswith(pref)]
    assert len(c) == 1, (pref, len(c)); return c[0]

def gravar(d, nome, plano):
    with open(os.path.join(d, nome), "w", encoding="utf-8", newline="\n") as f:
        for p in plano: f.write(json.dumps(p, ensure_ascii=False) + "\n")
    print(nome, len(plano))

def explicacoes(d):
    Q = carregar(d, "questions"); plano = []
    for pref, old, new in EXPLICACOES:
        q = _acha(Q, pref); e = q["explanation"]
        assert e.count(old) == 1, (pref, e.count(old))
        plano.append(item(q, {"explanation": e.replace(old, new)}, ["explicacao_coerente"]))
    gravar(d, "plano_r2_explicacoes.jsonl", plano)

def alternativas(d):
    Q = carregar(d, "questions"); plano = []
    for pref, i, old, new in ALTERNATIVAS:
        q = _acha(Q, pref); ops = list(q["options"])
        assert ops[i] == old, (pref, ops[i])
        ops[i] = new
        plano.append(item(q, {"options": ops}, ["alternativa_truncada"]))
    gravar(d, "plano_r2_alternativas.jsonl", plano)

# ------------------------------------------------------------------------------------------- aposentar quase duplicadas
# Grupos conferidos à mão (mesma pergunta e mesma resposta, redação diferente). Mantém-se 1 por grupo.
DUPLICADAS = [
    ["de3a2742", "98845e55"], ["9c9fc4a4", "0a8d4f25"], ["63460996", "559f19eb"], ["7120d873", "f85bb7df"], ["3a53f08c", "0297d00d"],
    ["f189bc8a", "80ddfbec"], ["7586151c", "681b2a43"], ["f56f4683", "12bd03d6"], ["99b6d5b0", "5fab33b7"], ["14b519bd", "007c581e"],
    ["e8240f82", "3fe7a535"], ["4e6945f2", "4e0f7406", "aecccfef"], ["f3182876", "0d975e7d"], ["883c4484", "1cdfb500"], ["6bb5f17a", "2af798b8"],
    ["85245cf2", "5f4bee5a"], ["845cd832", "805077bc"], ["da230613", "ce269d0a"], ["bd52b232", "943ea34c"], ["de095042", "a3d452c0"],
    ["d8b471dd", "d59b4170", "ef07befc"], ["10c8cb99", "0bf357b5"], ["7e45ff44", "4815d95e", "74a427e2"], ["63277716", "b9191ea1"],
    ["86823877", "2627d15c"], ["d8ff093d", "b27a209a"], ["e3ab6490", "ca56d92c"], ["e6b2ea2c", "9b0d9c4e"], ["6a9b6f52", "36921f4a"],
    ["f81bf1ff", "0f74f208"], ["4c98e406", "b8f428d1"], ["23ebfac1", "c3545cd1"], ["aab69c68", "2069a2ca"], ["87afd2d6", "303bb17b"],
    ["d64b6dd5", "350a8b1a"], ["811cb321", "4dd03f9c"], ["9cd5f045", "95a18685"], ["08198099", "784aaa69", "a429bc30"],
    ["48ba8571", "bd90c4ef"], ["17538dcf", "1e0c65aa"], ["458ac5c7", "b4a4d40b"], ["60bbe3b3", "f3ac165a"], ["244ac0f1", "9abbb758"],
    ["1b17e0e5", "f826e69b"], ["66c2e47d", "79039aa5"], ["5bd344d4", "d9e26fb8"], ["92e5210c", "b0e73585"], ["b0d6e3c7", "d7b8c550"],
]
TETO_FAMILIA = 5   # variantes paramétricas (mesmo enunciado a menos de números/letras de conjunto) mantidas por família e tópico
PISO_TOPICO = 20   # nunca deixar um tópico com menos questões servíveis que isso por causa desta rodada

import collections, re

def esqueleto(s):
    return re.sub(r"\s+", " ", re.sub(r"(?<![A-Za-zÀ-ú])[A-F](?![a-zà-ú])", "L", re.sub(r"\d[\d.,]*", "#", s))).strip()

def _servivel(d):
    P = {r["question_id"]: r for r in carregar(d, "provenance")}
    F = {r["question_id"] for r in carregar(d, "flags") if r["estado"] == "quarentena"}
    T = collections.Counter(r["question_id"] for r in carregar(d, "translations"))
    uso = json.load(open(os.path.join(d, "uso.json")))
    S = [q for q in carregar(d, "questions") if q["id"] not in F and P.get(q["id"], {}).get("review_state") not in ("aposentada", "em_revisao")]
    nota = lambda q: (T[q["id"]], int(uso.get(q["id"], 0)), len(q["explanation"] or ""))  # preserva tradução e histórico, depois a explicação mais completa
    return S, P, nota

def _ordenar_diverso(v, nota):
    """Ordem de preferência: melhor nota primeiro, intercalando dificuldades e gabaritos para a amostra mantida ser variada."""
    rest = sorted(v, key=lambda q: (tuple(-x for x in nota(q)), q["id"])); out = []
    while rest:
        dif = collections.Counter(q["difficulty"] for q in out); gab = collections.Counter(q["correct_index"] for q in out)
        q = min(rest, key=lambda q: (dif[q["difficulty"]], gab[q["correct_index"]], rest.index(q)))
        rest.remove(q); out.append(q)
    return out

def familia(q, modo):
    """Chave da família paramétrica. modo 'enunciado': enunciado igual a menos de números/letras. modo 'explicacao' (2ª passada, só as
    famílias-template "X resulta de quem…"): mesmo começo de enunciado e mesma explicação a menos de dados entre ()[]{}'' e números
    (pega tabelas SQL e fechos de dependência funcional, cujo enunciado varia nos dados)."""
    if modo == "enunciado": return esqueleto(q["prompt"])
    e = q["explanation"] or ""
    if "resulta de quem" not in e: return None
    return esqueleto(q["prompt"])[:50] + " || " + esqueleto(re.sub(r"\[[^\]]*\]|\{[^}]*\}|\([^)]*\)|'[^']*'", "", e))

def aposentar_plano(d, modo="enunciado"):
    S, P, nota = _servivel(d); por_id = {q["id"]: q for q in S}; plano = []
    for g in (DUPLICADAS if modo == "enunciado" else []):
        v = [next(q for q in S if q["id"].startswith(p)) for p in g]
        assert len({q["subject"] for q in v}) == 1, g
        v.sort(key=lambda q: (tuple(-x for x in nota(q)), q["id"]))
        for q in v[1:]: plano.append({"id": q["id"], "motivo": "quase_duplicada", "mantida": v[0]["id"], "tem_proveniencia": q["id"] in P})
    fora = {p["id"] for p in plano}
    fam = collections.defaultdict(list)
    for q in S:
        k = familia(q, modo)
        if q["id"] not in fora and k: fam[(q["catalog_node_id"], k)].append(q)
    topico = collections.Counter(q["catalog_node_id"] for q in S if q["id"] not in fora)
    cand = collections.defaultdict(list)  # por tópico: (posição na família, questão, mantida)
    for (no, sk), v in fam.items():
        if len(v) <= TETO_FAMILIA or "#" not in sk and "L" not in sk: continue
        o = _ordenar_diverso(v, nota)
        for pos, q in enumerate(o[TETO_FAMILIA:], TETO_FAMILIA): cand[no].append((pos, q, o[0]["id"]))
    for no, c in cand.items():
        verba = max(0, topico[no] - PISO_TOPICO)
        for pos, q, m in sorted(c, key=lambda x: (-x[0], x[1]["id"]))[:verba]:  # tira primeiro as variantes mais "fundas" das maiores famílias
            plano.append({"id": q["id"], "motivo": "familia_repetitiva", "mantida": m, "tem_proveniencia": q["id"] in P})
    sai = {p["id"] for p in plano}
    assert len(sai) == len(plano) and not sai & {p["mantida"] for p in plano}, "a mantida de um grupo não pode ser aposentada"
    gravar(d, "plano_r2_aposentar.jsonl" if modo == "enunciado" else "plano_r2_aposentar2.jsonl", plano)
    print(collections.Counter(p["motivo"] for p in plano), "sem proveniência:", sum(not p["tem_proveniencia"] for p in plano))
    rest = collections.Counter(q["subject"] for q in S if q["id"] not in {p["id"] for p in plano})
    print("matérias com questão servível depois:", len(rest), "| menor:", rest.most_common()[-3:])

NOTA = "defeitos2_r2: {motivo} (mantida {mantida})"

def aposentar_aplicar(d, lote, N=200, arquivo="plano_r2_aposentar.jsonl"):
    """UPDATE review_state='aposentada' (ou INSERT da linha de proveniência, origin legado_nao_registrado, se não houver).
    Uma instrução SQL por bloco (atômica), com log em editorial_revisao_log (tabela question_provenance, campo review_state;
    antes = linha anterior {review_state, review_note, reviewed_at} ou null se a linha não existia)."""
    from prodwrite import run
    plano = [json.loads(l) for l in open(os.path.join(d, arquivo), encoding="utf-8")]
    tot = collections.Counter()
    for i in range(0, len(plano), N):
        payload = json.dumps([{"id": p["id"], "nota": NOTA.format(**p)} for p in plano[i:i + N]], ensure_ascii=False)
        assert "$apo$" not in payload
        sql = f"""with ch as (select * from jsonb_to_recordset($apo${payload}$apo$::jsonb) as x(id uuid, nota text)),
alvo as (select ch.id, ch.nota, p.question_id is not null existe,
           case when p.question_id is null then null else jsonb_build_object('review_state', p.review_state, 'review_note', p.review_note, 'reviewed_at', p.reviewed_at) end antes
         from ch left join public.question_provenance p on p.question_id = ch.id
         where p.question_id is null or p.review_state in ('vigente', 'renovada')),
lg as (insert into public.editorial_revisao_log(lote, tabela, row_id, locale, campo, antes, depois, regras, revisor_tipo)
       select '{lote}', 'question_provenance', id, null, 'review_state', antes, jsonb_build_object('review_state', 'aposentada', 'review_note', nota),
              array['aposentar_redundante'], 'agente_ia' from alvo returning 1),
up as (update public.question_provenance p set review_state = 'aposentada', review_note = a.nota, reviewed_at = now(), updated_at = now()
       from alvo a where a.existe and p.question_id = a.id returning 1),
ins as (insert into public.question_provenance(question_id, origin, review_state, review_note, reviewed_at)
        select id, 'legado_nao_registrado', 'aposentada', nota, now() from alvo where not existe returning 1)
select (select count(*) from ch) total, (select count(*) from alvo) casou, (select count(*) from lg) logados,
       (select count(*) from up) atualizados, (select count(*) from ins) inseridos"""
        r = run(sql)[0]; tot.update(r)
        if r["casou"] != r["total"] or r["logados"] != r["casou"]: print("ATENÇÃO bloco", i, r)
    print(lote, dict(tot))

def aposentar_reverter(lote):
    from prodwrite import run
    sql = f"""with g as (select * from public.editorial_revisao_log where lote = '{lote}' and tabela = 'question_provenance' and revertido_em is null),
up as (update public.question_provenance p set review_state = g.antes->>'review_state', review_note = g.antes->>'review_note',
         reviewed_at = (g.antes->>'reviewed_at')::timestamptz, updated_at = now()
       from g where g.antes is not null and p.question_id = g.row_id and p.review_state = 'aposentada' and p.review_note = g.depois->>'review_note' returning g.id),
de as (delete from public.question_provenance p using g where g.antes is null and p.question_id = g.row_id and p.review_state = 'aposentada'
         and p.review_note = g.depois->>'review_note' returning g.id),
mk as (update public.editorial_revisao_log l set revertido_em = now() where l.id in (select id from up union all select id from de) returning 1)
select (select count(*) from g) alvo, (select count(*) from up) restaurados, (select count(*) from de) removidos"""
    print(run(sql)[0])

if __name__ == "__main__":
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
    c = sys.argv[1]
    if c in ("explicacoes", "alternativas", "aposentar_plano"): globals()[c](*sys.argv[2:])
    elif c == "aposentar_aplicar": aposentar_aplicar(sys.argv[2], sys.argv[3], arquivo=sys.argv[4] if len(sys.argv) > 4 else "plano_r2_aposentar.jsonl")
    elif c == "aposentar_reverter": aposentar_reverter(sys.argv[2])

# ------------------------------------------------------------------------------------------- traduções en/es das questões cujo pt mudou
# Automático: sobrescritos Unicode (mesma função do pt + pontuais por id) e citações "…" truncadas -> alternativa traduzida completa.
# Manual: as frases reescritas no pt pela rodada 2 (referências posicionais), traduzidas à mão. (prefixo, locale, antigo, novo)
TRAD_MANUAL = [
    ("4d5cc301", "en", "ΔHf(CH4) = [ΔH(A) + 2 x ΔH(H2)] - ΔH(comb. CH4)", "ΔHf(CH4) = [ΔH(CO2) + 2 × ΔH(H2O)] − ΔH(comb. CH4)"),
    ("4d5cc301", "es", "ΔHf(CH4) = [ΔH(A) + 2 x ΔH(H2)] - ΔH(comb. CH4)", "ΔHf(CH4) = [ΔH(CO2) + 2 × ΔH(H2O)] − ΔH(comb. CH4)"),
    ("5155e1a1", "en", "In the last set, Cl- has", "In the set with Na+, Cl- and Mg2+, Cl- has"),
    ("5155e1a1", "es", "En el último conjunto, el Cl- tiene", "En el conjunto con Na+, Cl- y Mg2+, el Cl- tiene"),
    ("cffff9fd", "en", "The last one mixes legislative oversight", "The option of vertical electoral accountability exercised by the Legislature mixes legislative oversight"),
    ("cffff9fd", "es", "La última mezcla el control legislativo", "La opción de la accountability vertical electoral ejercida por el Legislativo mezcla el control legislativo"),
    ("ec187d5d", "en", "The first incorrect option describes the organic colonial layout, the opposite of the rational modernist plan. The second recalls port cities of spontaneous growth, without prior planning. The third confuses it with private subdivisions,",
     "The grid of irregular streets around the mother church describes the organic colonial layout, the opposite of the rational modernist plan. The concentric rings around a port recall port cities of spontaneous growth, without prior planning. The isolated garden neighborhoods linked to a private commercial center confuse it with private subdivisions,"),
    ("ec187d5d", "es", "La primera alternativa incorrecta describe el trazado colonial orgánico, opuesto al plan racional modernista. La segunda recuerda a ciudades portuarias de crecimiento espontáneo, sin proyecto previo. La tercera se confunde con loteos privados,",
     "La trama de calles irregulares en torno a la iglesia matriz describe el trazado colonial orgánico, opuesto al plan racional modernista. Los anillos alrededor de un puerto recuerdan a ciudades portuarias de crecimiento espontáneo, sin proyecto previo. Los barrios jardín conectados a un centro comercial privado se confunden con loteos privados,"),
]
CITA = re.compile(r"([\"“«])([^\"”»]*?)(?:…|\.\.\.)([\"”»])")

def _sobresc(s, qid):
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "pipeline"))
    import padrao_editorial as PE
    if s is None: return s
    s, _ = PE.sobrescritos(s)
    for pre, rx, novo in PE.SOBRESC_PONTUAIS:
        if qid.startswith(pre): s = re.sub(rx, novo, s)
    return s

def traducoes_plano(d):
    """Lê do banco (somente leitura) as traduções atuais das questões alteradas pelos lotes defeitos2_* e grava plano_r2_traducoes.jsonl."""
    import prodread
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "pipeline"))
    import padrao_editorial as PE
    rows = prodread.select("""select t.question_id::text id, t.locale, t.prompt, t.options, t.explanation from question_translations t
        where t.question_id in (select row_id from editorial_revisao_log where lote like 'defeitos2%' and tabela = 'questions' and revertido_em is null)
        order by 1, 2""")
    with open(os.path.join(d, "translations_alvo_antes.jsonl"), "w", encoding="utf-8", newline="\n") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    plano, falhas, viol, usados = [], [], [], set()
    for r in rows:
        antes = {"prompt": r["prompt"], "options": list(r["options"]), "explanation": r["explanation"]}
        man = {k: (v if k != "options" else list(v)) for k, v in antes.items()}; rc = {c: [] for c in antes}
        for i, (pre, loc, old, new) in enumerate(TRAD_MANUAL):
            if r["id"].startswith(pre) and r["locale"] == loc:
                if old not in (man["explanation"] or "") and _sobresc(new, r["id"]) in (man["explanation"] or ""): usados.add(i); continue  # já aplicada (reexecução)
                assert (man["explanation"] or "").count(old) == 1, (pre, loc)
                man["explanation"] = man["explanation"].replace(old, new); rc["explanation"].append("explicacao_coerente"); usados.add(i)
        dep = {"prompt": _sobresc(man["prompt"], r["id"]), "options": [_sobresc(o, r["id"]) for o in man["options"]], "explanation": _sobresc(man["explanation"], r["id"])}
        def cit(m):
            pal = m.group(2).split()
            for k in range(len(pal), 2, -1):  # a tradução da citação pode divergir na última palavra: encurta até casar com uma única alternativa
                c = [o for o in dep["options"] if o.startswith(" ".join(pal[:k]))]
                if len(c) == 1: break
            if len(c) != 1: falhas.append((r["id"], r["locale"])); return m.group(0)
            return m.group(1) + c[0].rstrip().rstrip(".") + m.group(3)
        if dep["explanation"]: dep["explanation"] = CITA.sub(cit, dep["explanation"])
        v = PE.invariantes(man, dep, pontual=True) + [x for x in PE.invariantes(man, {**dep, "explanation": man["explanation"]}) if x != "numeros:explanation"]
        if v: viol.append((r["id"], r["locale"], v)); continue
        for c in antes:
            if dep[c] != man[c]: rc[c].append("sobrescrito_ou_citacao")
        if dep != antes:
            plano.append({"tabela": "question_translations", "id": r["id"], "locale": r["locale"], "antes": antes, "depois": dep,
                          "regras": sorted({x for v in rc.values() for x in v}), "regras_campo": rc})
    assert usados == set(range(len(TRAD_MANUAL))), "correção manual sem alvo"
    gravar(d, "plano_r2_traducoes.jsonl", plano)
    print("traduções lidas:", len(rows), "| citações sem casar:", falhas, "| violações:", viol)

if __name__ == "__main__" and sys.argv[1] == "traducoes_plano": traducoes_plano(sys.argv[2])
