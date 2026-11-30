# Tradução do acervo en/es: progresso e processo (01/12/2026)

## Inventário (antes)
- 10.500 questões; 2.609 com en+es (todas completas, mesmo nº de alternativas, explicação presente); 7.891 sem tradução (~6,2M caracteres pt).
- catalog_node_translations: 993/993 nós em en e es (item 5 já estava completo; nada a fazer).
- App/RPC: tradução só vale se nº de alternativas bate; `explanation` cai para pt de forma independente se NULL.

## Estado (depois do lote L001)
- question_translations: 2.709 en / 2.709 es (+100 cada). Acervo traduzido: 25,8% (2.709/10.500) em ambos os idiomas; 7.791 restantes.
- Explicações: NENHUMA traduzida nesta rodada (aguardando o subagente de explicações). Para traduzir depois: comparar `pt_hash` do log do lote com hash atual de (prompt, options, explanation).
- `nao_traduzir`: nenhum item ainda (lote L001 não tinha Português/línguas). Regra no glossário; registrar em `i18n_lotes/nao_traduzir.csv`.

## Processo por lote (scripts/i18n)
1. `export_lote.py NOME N 'regex_raiz'` -> NOME.src.json (com pt_hash)
2. tradutor en + tradutor es (subagentes separados), glossário `GLOSSARIO_TRADUCAO.md`
3. `validar_lote.py NOME` (nº alternativas, vazio, números, proporção de tamanho)
4. revisor independente (corrige no JSON), revalidar
5. `carregar_lote.py NOME` (só INSERT, nunca sobrescreve; gera NOME.log.json)

## Reverter
`delete from question_translations where question_id in (<ids de i18n_lotes/L001.log.json>) and locale in ('en','es');` (as 2.609 antigas não foram tocadas; ids do L001 não tinham linha antes).

## Riscos
- Escala: 7.791 restantes ≈ 78 lotes de 100; custo é de tokens de subagentes, não de API paga.
- Termos sem glossário (ex.: Wilson/Lowi) traduzidos por equivalente corrente; ampliar glossário por área a cada lote.
- Validação automática não pega erro de sentido; revisor independente é obrigatório.
- Prioridade sugerida a seguir: Direito/Contabilidade/Admin pública restantes, depois matérias de maior uso; Português/línguas -> nao_traduzir.

## Rodada 2 (01/12/2026): lotes L002-L007, com explicações
- Carregados L002 a L007 (600 questões, ENEM: Álgebra/África, Análise combinatória, Brasil/Botânica/Antiguidade, Citologia/sociologia/cinema, Conjuntos/Corpo humano/Ecologia, Ecologia/Eletricidade). Prompt, alternativas E explicação (pt da exportação de 01/12, depois da reescrita; hash no log).
- Total em question_translations: 3.309 en / 3.309 es de 10.501 questões = 31,5% em cada idioma. Restam 7.192. Explicações en/es presentes em 3.209 (as 2.609 antigas + 100 de L001 sem explicação traduzida: L001 está só com prompt/options, explicação pendente).
- Pendências de atualização (NÃO sobrescritas): explicações en/es das 2.609 traduções antigas cujas pt foram reescritas; passada futura via comparação de hash. L001 (100) também sem explicação.
- nao_traduzir: CSV criado (vazio): os lotes ENEM não continham itens cujo objeto seja a língua. Raízes de Português/línguas (Interpretação de texto, Concordância e regência, Gêneros textuais, Vocabulário em contexto, Gramática, Ortografia, Sintaxe, Semântica, Expressões idiomáticas, Redação) ainda não exportadas: serão marcadas nao_traduzir.
- Defeitos do pt original encontrados (não corrigidos, traduções fiéis): explicações citando letras de alternativas embaralhadas (L004 item tombamento "Gabarito A"; L005 close-up "Gabarito D"; L006 ids 3bd94a60, 789fdb4d, ebe616f5, f189bc8a, f50dc22c, 5d602af0 "n(D)+n(A)"); L003 ARARA "letra B"; raiz "África" com conteúdo da América do Sul (L002); Manaus "sobre o Equador" (L004). Recomenda-se corrigir pt e depois atualizar en/es.
- Validador agora aceita separador de milhar equivalente (5 040 = 5.040 = 5,040).
- Custo de processo observado: ~2 tradutores + 1 revisor por lote de 100 (~5 min em paralelo). Revisor corrigiu 0-16 itens/idioma por lote (sobretudo es: "x y y", artigos, calques).
