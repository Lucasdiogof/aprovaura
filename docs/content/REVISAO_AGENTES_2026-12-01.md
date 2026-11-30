# Revisão por agentes e promoção — resumo (01/12/2026)

Tabelas completas (por fila, por matéria e motivos): `docs/content/REVISAO_AGENTES_TABELAS.md`. Amostra para conferência: `docs/content/AMOSTRA_REVISAO_AGENTES.md`. Protocolo: `docs/content/agentes/PROTOCOLO_REVISAO_AGENTES.md`.

## Resultado
- Revisadas por R1 (especialista) + R2 (cego) + R3 nas divergências: **1.435** (896 pendentes + 483 bloqueadas + 56 do lote-0022 elegíveis). Aprovadas **858**, corrigidas e aprovadas **384**, reescrita **78**, revisão humana **102**, rejeitadas **13**.
- Promovidas em produção: **1.242** (1.242 aprovadas; a que ficou fora por tópico sem nó único, `L2-humanas_ex-033`, foi promovida na conciliação de 01/12 no lote `acervo-20261201-r006`, nó Rios/Europa; `questions` 10.501). Ver `CONCILIACAO_2026-12-01.md`. Letras dos pareceres x letras finais: tabela de correspondência na amostra. Lotes `acervo-20261201-r001…r005`. `questions` 9.259 → 10.500.
- Cobertura: matérias com questão em produção **55 → 82 de 82**. Antigas (2.609) e todas as anteriores: md5 idêntico antes/depois; 0 prompts duplicados; 0 questão em nó com filhos.
- `content_coverage`: enem 4.572, vestibular 5.271, concurso 6.730, total único 10.500.
- Nós: 847 → 993 (+146 tópicos raiz com en/es; traduções em `integracao/revisao_i18n.txt`), 4 nós "Questões complementares". As questões promovidas existem **só em pt-BR** (en/es não existem; aceito pelo dono).
- Registro: `content_review_registry` com 1.435 decisões, `revisor_tipo='agente_ia'` (CHECK no banco); 1.241 vinculadas à questão promovida.

## O que não foi aprovado (e por quê)
- 101 `revisao_humana`: tema depende de norma/obra/dado sem fonte local (Plano Diretor 1995, Incoterms, CPC/NBC contábeis, ADI/Súmula, Ciência Política dos EUA, Psicologia/Pedagogia clássicas, PNE com vigência incerta, Lei 14.133/Lei 15.190 não legíveis no cache, regulamentos BCB/FGC). Gabaritos parecem corretos; falta lastro verificável.
- 69 `reescrita`: R2 apontou distratores fracos (não é erro de conteúdo; precisam de nova autoria dos distratores).
- 13 `rejeitadas`: duplicatas conceituais.
- Pendências humanas remanescentes: as 102 acima + 91 em aberto + 78 reescrita (ver `PENDENCIAS_REVISAO_HUMANA.md`).

## Riscos
- Revisão **por IA** (mesma família de modelos), não humana. R1 viu o gabarito ao "resolver às cegas" (a fila continha o gabarito); a independência real vem do R2/R3, que são cegos de fato.
- R2 resolveu boa parte **de memória**, sem consultar fonte local (declarado em vários relatórios); pareceres curtos. Matérias sem fonte local (filosofia, história, geografia, artes, literatura, gestão, TI) foram aprovadas por conceito consolidado de manual com acordo R1+R2, sem texto-fonte.
- O espelho de leis (`legis`) "sem revogação registrada" não prova vigência; apostamos nas anotações de redação lidas. Itens com dependência de lei recente (LC 236/2026, Lei 15.190/2025, Lei 15.438/2026 etc.) foram delimitados no enunciado ou enviados a humano.
- Sem `question_translations` para as 1.241 (app mostra pt nas demais línguas). Matérias novas no app usam fallback de rótulo (`subject_names.dart` não foi alterado: `lib/` fora do escopo).
- `tool/content/agents/test_agents.py`: 2 testes já falhavam antes (parser do enum de matérias lê um Dart que mudou); não é causado por esta entrega.

## Como reverter
`python tool/content/integracao/revisao_agentes_promocao.py prod reverter` (content_unpromote_batch dos 5 lotes, apaga os nós criados, o registro e o staging/lotes `acervo-20261201-r*`; recusa se houver histórico de usuário nas questões). Backup: `C:\dev\aura-backups\20261201_revisao\` (MANIFESTO.json com sha256, STAT_ANTES.json, STAT_DEPOIS.json). Migration: `supabase/rollbacks/20261223000100_content_review_registry.down.sql`.
