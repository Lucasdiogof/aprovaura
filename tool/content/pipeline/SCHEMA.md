# Formato dos lotes (JSONL) — AprovaAura expansão do acervo

Um lote vive em `tool/content/batches/<lote>/`. Autoria grava em `autoria/<area>.jsonl` (uma questão por linha, UTF-8).
O pipeline (`python tool/content/pipeline/run.py ...`) é quem muda `estado`; **autor nunca aprova o próprio conteúdo**.

## Questão (objeto JSON em uma linha)

| campo | regra |
|---|---|
| `id` | `<lote>-<area>-NNN` único (ex.: `L1-dirI-007`) |
| `materia` | slug de `curriculum/curriculum.json` (novas: `novas[].slug`; existentes: chaves de `existentes`) |
| `topico` | matérias novas: id de `novas[].topicos[].id` (ex.: `dir_penal.penas`). Existentes: `<slug>.<tema de 1º nível exatamente como em state/inventory_topics_l1.json>` |
| `categorias` | subconjunto de `["enem","vestibular","concurso"]`, conforme a matriz da matéria; individual por questão. **`["enade"]` vale sozinha**: ENADE nunca divide questão com outra categoria. A matéria pode ser qualquer das 120 do catálogo (`curriculum/disciplinas.json`); para as 38 sem matriz em arquivo o `topico` é `<disciplina>.<tema>` e a matriz fica no servidor (o `qc` só avisa `topico_nao_conferido`) |
| `idioma` | idioma do enunciado: `pt-BR`, `en` ou `es` (só para Inglês/Espanhol; explicação sempre em pt-BR). Não traduzir texto jurídico nem questões de língua |
| `dificuldade` | `facil` \| `medio` \| `dificil` |
| `enunciado` | texto completo e autocontido (mín. 40 caracteres), texto simples, sem HTML, sem imagem/figura/gráfico ("na figura abaixo"). Se precisar de dados, coloque a tabela em texto |
| `alternativas` | **4 (A–D) ou 5 (A–E)** strings, distintas, plausíveis, de tamanho parecido. 5 só para o app com `x-aura-options-max: 5` (ex.: ENADE e concursos que usam 5); na dúvida, 4 |
| `gabarito` | índice da correta (0–3 com 4 alternativas, 0–4 com 5). Sem padrão previsível; o equilíbrio A–D só se confere em conjuntos grandes (≥100). **Não force** quotas por letra em grupos pequenos |
| `preserve_option_order` | opcional, booleano (padrão `false`). `true` impede o embaralhamento da visão exportada (a ordem faz parte da questão, ex.: "I e II apenas", "somente a alternativa C"); vai para `content_question_staging.preserve_option_order` no `export-sql` |
| `explicacao` | ensina o raciocínio e diz **por que cada alternativa errada está errada** (mín. 200 caracteres) |
| `origem` | `autoral` (criada do zero) ou `autoral_baseada_em_referencias` (criada a partir do estudo de fonte oficial). **Nunca** copie/parafraseie prova, banco comercial ou questão de banca; nunca atribua a banca/instituição/ano |
| `referencias` | lista de `{"fonte": "<id de curriculum/sources.json>", "citacao": "art. 5º, LXVIII, CF/88"}`. **Obrigatória** para Direito, Legislação, Ética, Licitações, LDB, AFO/Contab. Pública, Redação Oficial, Saúde/SUS: sem citação exata e verificável a questão será rejeitada |
| `data_referencia` | `AAAA-MM-DD` da checagem do conteúdo mutável (legislação, atualidades, economia, índices). Obrigatória nesses casos |
| `verificacao` | para cálculo (Matemática, RL, Mat. Financeira, Estatística, Física, Química, Contabilidade/AFO numérica, SQL): `{"tipo":"python","codigo":"..."}`. O código (sympy/math/fractions/sqlite3 permitidos; sem rede/arquivos) deve definir `valores` (lista de 4 valores numéricos/str, na ordem das alternativas) e `correta` (valor esperado). O pipeline confere `valores[gabarito]==correta` e que só um valor coincide. Omita se não houver cálculo |
| `tags` | opcional, lista curta |

`estado` inicial: `"rascunho"` (o campo pode ser omitido). Não inclua `resolucao`, `revisao` nem hashes.

## Regras de qualidade (controles automáticos e revisão)
- Uma única resposta correta defensável; sem "todas as anteriores"/"nenhuma das anteriores"/"A e B".
- **O tamanho da alternativa não pode denunciar a correta** (o acervo antigo tem a correta mais longa em 62%): distratores tão específicos e detalhados quanto a correta. A meta é ausência de pista, **não** um percentual: não faça a correta sistematicamente a mais curta (viés inverso) nem encurte/estique texto só para equilibrar; reescreva as alternativas pelo conteúdo.
- Distratores baseados em erros reais de aluno; sem pegadinha de redação.
- Enunciado sem dado ambíguo; números coerentes; unidades explícitas.
- Conteúdo mutável (lei, súmula, índice, atualidade): só se tiver certeza do estado em `data_referencia`; no jurídico prefira dispositivos estáveis. **Não invente artigo, inciso, súmula, tema de repercussão geral ou número de lei.** Na dúvida, descarte a questão.
- Linguagem: português do Brasil com acentuação correta; sem marcas, nomes de pessoas reais em situações difamatórias, nem conteúdo sensível gratuito.
- Dificuldade: por mérito, SEM cota (a distribuição 30/45/25 foi removida: induzia a rotular `dificil` o que era recordação). `dificil` exige várias etapas/integração; ver PROTOCOLO_ESPECIALISTA.
- Não use o nome de nenhuma banca, instituição ou prova real no enunciado.

## Resolução independente (cega)
`run.py blind-export` gera `resolucao/<area>_cego.jsonl` com `id, materia, topico, idioma, enunciado, alternativas` (sem gabarito/explicação/verificacao).
O resolvedor grava `resolucao/<area>_respostas.jsonl` (schema v2, 29/11/2026): `{"id","resposta":0-3,"confianca","ambigua":false,"analise":[1 por alternativa],"evidencia":{"tipo":"calculo|conceito|dispositivo|interpretacao","texto","calculo","dispositivo"},"duvidas":[{"alternativa","tipo":"ambiguidade|fonte|calculo|enunciado","descricao"}]}`. `ingest-resolution` só aceita com evidência proporcional (`run.evidencia_ok`); sem ela a questão fica em revisão e entra em `*_reabrir.jsonl`.

## Revisão pedagógica e de fontes
Revisor independente grava `revisao/<area>_revisao.jsonl`: `{"id","parecer":"aprovado|ajustar|rejeitar","qualidade_explicacao":1-5,"distratores":"bons|fracos","fonte_verificada":true|false|null,"fonte_nota":"o que foi conferido e onde","motivos":["..."]}`.
`fonte_verificada=true` só se o revisor conferiu o texto da citação na fonte oficial (URL do `sources.json`) e a vigência na data de referência.

## Estados
`rascunho` → `aguardando_revisao` → `em_revisao` → `aprovada_validacao_automatizada` → (`revisao_especializada_pendente` p/ jurídico/contábil-normativo) → `publicavel`; saídas: `rejeitada` (com `motivo`), `desatualizada`.
Somente `publicavel` pode ir para o SQL de importação em **staging** (nunca direto no catálogo ativo).

## Validação e controles
Protocolo completo em `docs/content/PROTOCOLO_VALIDACAO.md`. Concordância alta não prova qualidade: o validador só vale se detectar controles.
`controles.py gerar --n 60 --seed 1` grava em `state/controles/`: `para_validador.jsonl` (`id` opaco `c-…`, `materia, enunciado, alternativas, gabarito, explicacao, referencias`; controles e íntegras misturados, sem marcador) e `verdade.jsonl` (`id, defeito|null, origem_id, fonte`; **nunca** mostrar ao validador).
Resposta do validador, uma linha por id: `{"id","veredito":"ok|defeito","tipo_defeito","confianca","nota"}`. `controles.py avaliar <respostas.jsonl>` imprime sensibilidade por tipo, especificidade, F1 e `CALIBRADO` (sens ≥ 0,7 em todos os tipos e espec ≥ 0,85) ou `NÃO CALIBRADO — não usar como prova de qualidade`. Testes: `python test_controles.py`.
