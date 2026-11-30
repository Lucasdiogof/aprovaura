# Acervos externos e adaptações (fluxo próprio)

Pacote recebido em 30/11/2026: `aprovaura-acervo-externo.zip` (curadoria externa; **sem aprovação pedagógica ou jurídica definitiva**). Extraído em `tool/content/externo/pacote_chatgpt/` (cópia de trabalho; os artefatos do pacote não são editados).

## Verificações locais feitas
- Manifesto `MANIFESTO_SHA256.txt`: 144/144 arquivos conferem, 0 divergentes.
- `validar.py` do pacote **não foi executado** (exige `jsonschema`, não instalado; não foi instalado pacote novo). Validação equivalente por `externo/importar_externo.py validar`: 9.225 registros, ids e hashes únicos, campos obrigatórios, gabarito dentro das alternativas, classe de licença A/B, estado `aguardando_revisao`, lista de HTML/MathML permitida, nenhum script/handler. Achados: 6 registros com tags fora da lista e 3 com 5 alternativas (retidos).
- Scripts do pacote revisados por leitura (validar/consolidar/extrair); não foram executados (reprocessamento exige baixar fontes e um clone de repositório).

## Composição (separada de qualquer contagem do app)
| Contagem | Valor |
|---|---:|
| Coletadas (JSONL) | 9.225 (8.079 discursivas, 1.074 múltipla escolha, 72 resposta curta) |
| Idioma | 9.030 em inglês, 195 em português (REAMAT) |
| Licença | CC BY 4.0: 8.958 · CC BY-SA 3.0: 147 · CC BY-SA 4.0: 48 · OGL 3.0: 72 |
| Candidatas objetivas (4 alternativas) | 1.049 (biologia 841, física 169, estatística 38, matemática 1) |
| Traduzidas | 0 |
| Adaptadas (discursiva → objetiva) | 0 (piloto de 50 preparado) |
| Aprovadas por IA | 0 |
| Aguardando revisão humana | 9.225 (todas) |
| Publicáveis / publicadas | 0 / 0 |

Traduções não contam como exercício único. Itens externos **não somam** na meta de 20 mil até aprovação humana e política de produto.

## Regras do fluxo (`tool/content/externo/importar_externo.py`)
- `origem_tipo = externa_recurso_aberto`; nunca `autoral`; rótulo de exibição "material educacional aberto", sem atribuir a ENEM/vestibular/concurso.
- Preserva id, hash, URL de prova e gabarito, data da revisão, licença, crédito e `outras_origens`. Texto original, tradução e explicação do aprendiz ficam em **campos separados**.
- Embaralhamento **desabilitado** (decisão editorial do pacote); piloto objetivo mantém a ordem original. 68 candidatas têm expressões dependentes de posição ("all of the above", "both A and B") e foram excluídas do piloto.
- Dedupe: exato contra legado/staging e interno; 352 semelhanças do pacote ficam fora do piloto até decisão editorial.
- Licenciamento: só revisões históricas CC BY 4.0 fixadas (não substituir por versões atuais, hoje CC BY-NC-SA). CC BY-SA (REAMAT) exige ShareAlike em tradução/adaptação: **fora do piloto**; avaliar termos Premium/exportação (sem restrição adicional ao material licenciado). Fontes brasileiras C/D/E/F: só referência, nada importado.
- Discursivas: fluxo distinto; só exercícios com resposta curta e única publicada pela fonte, sem imagem, sem partes (a)(b), CC BY. A solução publicada é o gabarito; distratores por erros típicos; validação cega independente.

## Pilotos locais
- `staging/objetivas_piloto.jsonl`: 48 itens (biologia 24, física 14, estatística 9, matemática 1) — próximos passos: tradução PT/ES fiel, explicação própria, mapeamento, revisão pedagógica independente.
- `staging/discursivas_piloto.jsonl`: 50 itens (física 14, matemática 10, química 10, estatística 8, biologia 5, economia 3) — próximos passos: situação-problema, alternativas por erros típicos, tradução, validação cega.

SHA-256 do ZIP original (Downloads): e76e2bd8878c2a4cd4d3cc4e7ba9621840f3f34e429dc31c1eb821bce61ec190. A pasta extraída fica fora do git (56 MB); reextrair do ZIP.
