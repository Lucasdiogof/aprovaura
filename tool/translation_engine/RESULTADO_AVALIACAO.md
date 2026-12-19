# Avaliacao da Translation Engine (2026-12-15)

**Veredito: NAO atinge, simultaneamente, >=90% de economia de tokens e qualidade GPT/Claude com zero erro conceitual.**

## Volume pendente (leitura do Supabase de producao, somente SELECT)
| Tipo | Pendente por idioma (EN e ES iguais) | Caracteres/idioma |
|---|---|---|
| Questoes | 1.866 de 18.516 | 2,06 M |
| Fichas teoricas | 963 em producao; 442 sem traducao nem nos pacotes R01-R06 | 1,8 M (442) |
| Flashcards | 0 em producao (4.884 traduzidos); 315 do pacote local R32 ainda nao importados | 0,05 M |
| Trilhas, passos, temas de redacao, dossies, catalogo | 0 | 0 |
Total a traduzir por idioma ~3,9 M caracteres (~1,1 M tokens de fonte). Direto por IA: ~3,5 M tokens (fonte + EN + ES).

## Memoria: 7.982 x 7.604
7.604 = traducoes unicas (1.042 fichas + 6.562 questoes). Os 378 a mais eram a mesma ficha lida de varios pacotes R01-R06 (cumulativos). O `seed` agora informa unicas x repetidas.

## Medicoes (50 itens: 40 questoes + 10 fichas, 43 disciplinas, EN+ES = 100 traducoes; referencia = traducoes existentes GPT/Claude)
| Motor | Velocidade | chrF vs ref | Aprovado na validacao estrutural |
|---|---|---|---|
| LibreTranslate (CPU) | ~1.100 car/s | 73,2 | 86% (altera numeros; deixa ES/EN misturado) |
| gemma3:12b (RTX 4070 Ti) | ~94 car/s | 75,9 | 91% |
| TranslateGemma 12b | ~90 car/s | 73,7 | 81% (troca `·` por `*`, inventa expansoes de siglas) |
Leitura humana de amostras: gemma3 erra termos ("verbal regency", "economy" por "savings", "Resolution"); TranslateGemma acerta mais, mas ainda inventa nomes ("Saeb (National Assessment...)") e altera simbolos de formulas. Nenhum e equivalente a GPT/Claude.

## Portao de qualidade local (sem tokens): 100 traducoes boas + 200 com erro injetado
| | Sinaliza (%) |
|---|---|
| Traducoes boas (falso positivo) | validacao 15 / juiz LLM 23 / uniao 52 |
| Erros injetados (recall) | validacao 40 / juiz 78 / uniao 91 |
Para pegar ~90% dos erros, ~50% das traducoes boas iriam para revisao cara => economia ~0 a 47%. Com so o juiz (23% de alarme falso, 22% dos erros escapam) a economia seria ~53-76% e ainda deixaria erros passarem.

## Conclusao
Com modelos locais gratuitos que cabem na GPU (12 GB) nao ha como ter >=90% de economia **e** zero erro conceitual. Servicos pagos estao fora do escopo. Modelos maiores (Gemma 4 31B etc.) nao cabem sem offload lento e nao foram validados.
O que continua valendo sem MT: validacao estrutural automatica (formulas, tabelas, numeros, gabarito, limites), memoria/reuso, exportacao SQL incremental. Podem validar traducoes feitas pelo GPT por custo zero de tokens.
