# AprovAura · Operação Asas de Águia C149 Work

Operação de 17/12/2026, com três lotes confirmados em produção pelo Supabase.

| Métrica | Resultado |
| --- | ---: |
| Serváveis na abertura | 27.910 |
| Serváveis na verificação final | 28.081 |
| Meta global atingida | 93,60% de 30.000 |
| Crescimento observado no banco | 171 |
| Contribuição própria confirmada | 155 |
| Variação fora dos lotes C149 Work | 16 |
| Avanço atribuível ao C149 Work | 0,52 ponto percentual |
| Disciplinas e piso de cobertura | 82 disciplinas, mínimo de 102 questões |

| Lote | Pindorama | EPE | MPES | Ifes | Serváveis |
| --- | ---: | ---: | ---: | ---: | ---: |
| `oficial:c149-wk-01` | 50 | 4 | 0 | 0 | 54 |
| `oficial:c149-wk-02` | 29 | 4 | 6 | 12 | 51 |
| `oficial:c149-wk-03` | 1 | 6 | 1 | 42 | 50 |
| **Total** | **80** | **14** | **7** | **54** | **155** |

## Triagem e validação

- Pindorama produziu 799 registros extraídos dos 20 cadernos. O checkpoint C125 registra 31 anuladas e uma extração para revisão. As duas partes do RAR enviadas depois reproduziram a lista de arquivos do primeiro pacote.
- Na primeira triagem de Pindorama e do checkpoint EPE, 314 repetições exatas foram removidas dentro do inventário. Das 556 entradas enviadas ao confronto inicial, 256 já coincidiam com uma chave promovida ou com o texto de produção. A comparação adicional sinalizou 13 coincidências entre as remanescentes, das quais uma por alta sobreposição lexical.
- Em passagens adicionais, 602 extrações da EPE, 1.029 do MPES em perfis selecionados e 212 do Ifes para questões 21–50 passaram pelo confronto automático inicial. Entre as 212 do Ifes, houve 99 coincidências textuais de produção e 15 repetições no restante do inventário. As métricas das passagens têm sobreposição com as métricas anteriores.
- As três simulações finais executaram os mesmos comandos de promoção com rollback. A trava de escrita na tabela de questões protegeu a checagem final e a promoção contra gravações concorrentes. Os filtros finais retiveram 23 entradas por identidade, similaridade ou outras condições de elegibilidade.
- O lote publicado foi confirmado por junção entre staging, proveniência e a view de serváveis. Há 155 chaves de origem distintas, 155 enunciados normalizados distintos, 80 questões de quatro alternativas e 75 de cinco. Todas têm explicação e índice coerente com a letra do gabarito registrada na proveniência.
- A rotina reconheceu duplicatas por chave, normalização de texto, trechos compartilhados, alternativas e similaridade de lexemas, com revisão editorial das selecionadas. A similaridade é heurística. As 260 entradas do MPES com revisão especializada pendente permaneceram fora da publicação.
- A proveniência conserva arquivo, página, SHA-256 e gabarito oficial. A autorização de reutilização foi registrada conforme declaração do responsável e os registros anteriores do projeto. As licenças institucionais e direitos de terceiros seguem sem verificação independente.

## Fontes

- [CONSULPAM · Pindorama 001/2026](https://www.consulpam.com.br/index.php?acao=ver&id=840&menu=concursos)
- [FGV · EPE, edital 02/2024](https://conhecimento.fgv.br/concursos/epe24/2)
- [FGV · MPES 2026](https://conhecimento.fgv.br/concursos/mpes26)
- [Ifes · Técnicos-Administrativos, edital 02/2023](https://www.ifes.edu.br/processosseletivos/servidores/item/2954-concurso-publico-02-2023-tecnicos-administrativos)

## GitHub

Branch `feat/questoes-oficiais-c149-work`, criada a partir de `55364ae3`.

| Entrega | Commit |
| --- | --- |
| Triagem de Pindorama e do checkpoint EPE | `ea7a7c4bed7b2bd2a79d658d239b163085fd7cbd` |
| Promoção 01 | `b58628c82a350659641f5bb39dc230d2b51988ed` |
| Promoção 02 | `ae77b780d83243016fe08c5248cb8c79c5db7f2e` |
| Promoção 03 | `7fb14f5a5e5aeeebc9f2cbcd6264d29190f28ba7` |
