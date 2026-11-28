# Geradores determinísticos por família (protocolo)
Código: `tool/content/geradores/` (`gerador.py` 7 famílias, `familias_v2.py` 19, `certificar.py`, `test_gerador.py`). Nada é publicado; saída entra no pipeline como autoria do lote.

## Contrato de uma família
Função `fam_*(rng)` que sorteia parâmetros e FORMULAÇÕES distintas, calcula a resposta, devolve distratores derivados de erros reais de aprendizagem (`(valor, erro)`), passos da resolução e `verificacao.codigo` (recálculo independente executado no teste e na promoção). Registro em `FAMILIAS = {nome: (matéria, tópico, categorias, função)}`; objetivo pedagógico = enunciados + erros; dificuldade declarada por família.
Famílias hoje: juros simples/compostos, desconto comercial, percentual sucessivo, regra de três composta, média ponderada, mediana, desvio padrão, probabilidade (urna), combinatória/arranjo, MRU/MRUV, energia elétrica, molaridade, diluição, pH (estequiometria), depreciação, ponto de equilíbrio, binário, laço (simples e condicional), SQL (contagem), elasticidade, multiplicador keynesiano, PA, MMC.

## Ciclo de revisão por família
1. Testes (`python test_gerador.py`): 400 sementes por família — 4 alternativas distintas, uma só correta recalculada, explicação sem referência posicional, gabarito em todas as posições, ≥6 enunciados distintos, tópico coerente.
2. Revisão independente de lógica e pedagogia por família (IA, não o autor): `docs/content/geradores_revisao_familias.jsonl` (1ª rodada: 17 certificar/9 ajustar) e `..._v2.jsonl` (2ª: 6 certificar/3 ajustar).
3. Amostra independente das QUESTÕES geradas (3 por família): `tool/content/geradores/amostra_revisada_lote0007.jsonl` — 47 aprovadas/29 ajustar; todos os gabaritos recalculados conferem; o que falhou foi realismo, enunciado e distrator, não conta.
4. `certificar.py registrar` grava o hash do código revisado; QUALQUER edição da função tira a certificação. `certificar.py aplicar <lote> <amostra> --sim` promove só famílias certificadas com amostra 100% aprovada; marca `familia_certificada:<nome>@<hash>`, `resolucao.metodo=verificacao_computacional`, `revisao.parecer=aprovado_por_familia` (distinguíveis das autorais).
5. Dedupe/qc continuam valendo (não foram enfraquecidos): ~30% das geradas são barradas por similaridade — o dedupe é o limitador real de capacidade; mais formulações > mais parâmetros.

## Limites honestos
Validação matemática do código ≠ validação pedagógica: realismo, ambiguidade e adequação de nível só aparecem na revisão humana/IA. Revisão por IA não é humana. Famílias sem recertificação não promovem questões. Capacidade de enunciados distintos ≠ capacidade de questões únicas após o dedupe.
Pendentes de recertificação: molaridade, mediana, ph_estequiometria (reprovadas na amostra v2) e laco_repeticao, percentual_sucessivo, regra_tres_composta, prob_urna (corrigidas após a amostra).
