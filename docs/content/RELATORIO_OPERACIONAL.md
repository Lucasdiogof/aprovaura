# Relatório operacional do pipeline (gerado por `pipeline/relatorio_operacional.py`)

Inclui estados fora da contagem canônica (`desatualizada`, `bloqueado_infra`), que continuam identificáveis aqui.

| lote | desatualizada | publicavel | rejeitada | revisao_especializada_pendente |
|---|---|---|---|---|
| lote-0001 | 0 | 196 | 49 | 95 |
| lote-0002 | 0 | 455 | 242 | 161 |
| lote-0003 | 0 | 41 | 9 | 0 |
| lote-0004 | 0 | 38 | 12 | 0 |
| lote-0005 | 0 | 575 | 670 | 230 |
| lote-0006 | 0 | 713 | 667 | 145 |
| lote-0007 | 184 | 74 | 128 | 0 |
| lote-0008 | 41 | 831 | 1176 | 0 |
| lote-0009 | 34 | 515 | 2025 | 0 |
| lote-0010 | 301 | 232 | 715 | 0 |

Total desatualizadas: **560** · bloqueado_infra: **0**

## Desatualizadas por família (retiradas por alteração da família; regenerar com a família certificada)

| lote | família | questões | motivo |
|---|---|---|---|
| lote-0007 | binario | 3 | gerador_v2:familias ajustadas apos revisao independente; regeradas em gerador_c |
| lote-0007 | comb_arranjo | 3 | gerador_v2:familias ajustadas apos revisao independente; regeradas em gerador_c |
| lote-0007 | depreciacao | 14 | auditoria_certificacao:familia perdeu a certificacao (codigo alterado) |
| lote-0007 | desconto_comercial | 3 | gerador_v2:familias ajustadas apos revisao independente; regeradas em gerador_c |
| lote-0007 | desvio_padrao | 4 | gerador_v2:familias ajustadas apos revisao independente; regeradas em gerador_c |
| lote-0007 | diluicao | 13 | auditoria_certificacao:familia perdeu a certificacao (codigo alterado) |
| lote-0007 | energia_eletrica | 12 | auditoria_certificacao:familia perdeu a certificacao (codigo alterado) |
| lote-0007 | juros_compostos | 4 | gerador_v2:familias ajustadas apos revisao independente; regeradas em gerador_c |
| lote-0007 | juros_simples | 7 | gerador_v2:familias ajustadas apos revisao independente; regeradas em gerador_c |
| lote-0007 | laco_condicional | 1 | gerador_v2:familias ajustadas apos revisao independente; regeradas em gerador_c |
| lote-0007 | laco_repeticao | 9 | conciliacao_28_11:gerada antes das correcoes/certificacao da familia; substituida por regeracao com familia certificada (lote-0008) |
| lote-0007 | media_ponderada | 4 | gerador_v2:familias ajustadas apos revisao independente; regeradas em gerador_c |
| lote-0007 | mediana | 16 | conciliacao_28_11:gerada antes das correcoes/certificacao da familia; substituida por regeracao com familia certificada (lote-0008) |
| lote-0007 | mmc_periodos | 5 | gerador_v2:familias ajustadas apos revisao independente; regeradas em gerador_c |
| lote-0007 | molaridade | 9 | conciliacao_28_11:gerada antes das correcoes/certificacao da familia; substituida por regeracao com familia certificada (lote-0008) |
| lote-0007 | mruv | 7 | gerador_v2:familias ajustadas apos revisao independente; regeradas em gerador_c |
| lote-0007 | percentual_sucessivo | 12 | conciliacao_28_11:gerada antes das correcoes/certificacao da familia; substituida por regeracao com familia certificada (lote-0008) |
| lote-0007 | ph_estequiometria | 6 | conciliacao_28_11:gerada antes das correcoes/certificacao da familia; substituida por regeracao com familia certificada (lote-0008) |
| lote-0007 | ponto_equilibrio | 16 | auditoria_certificacao:familia perdeu a certificacao (codigo alterado) |
| lote-0007 | prob_urna | 8 | conciliacao_28_11:gerada antes das correcoes/certificacao da familia; substituida por regeracao com familia certificada (lote-0008) |
| lote-0007 | regra_tres_composta | 16 | conciliacao_28_11:gerada antes das correcoes/certificacao da familia; substituida por regeracao com familia certificada (lote-0008) |
| lote-0007 | sql_contagem | 6 | gerador_v2:familias ajustadas apos revisao independente; regeradas em gerador_c |
| lote-0007 | velocidade_media | 6 | auditoria_certificacao:familia perdeu a certificacao (codigo alterado) |
| lote-0008 | escala_proporcao | 10 | reauditoria_seguranca:familia_corrigida_aguarda_recertificacao |
| lote-0008 | ponto_equilibrio | 6 | auditoria_certificacao:familia perdeu a certificacao (codigo alterado) |
| lote-0008 | tabela_frequencia | 25 | reauditoria_seguranca:familia_corrigida_aguarda_recertificacao |
| lote-0009 | ligacoes_covalentes | 4 | reauditoria_seguranca:familia_corrigida_aguarda_recertificacao |
| lote-0009 | tabela_frequencia | 30 | reauditoria_seguranca:familia_corrigida_aguarda_recertificacao |
| lote-0010 | elasticidade_preco | 8 | reauditoria:familia_corrigida_aguarda_recertificacao |
| lote-0010 | somase_planilha | 143 | reauditoria:familia_corrigida_aguarda_recertificacao |
| lote-0010 | sql_agregacao | 150 | correcao_nome_familia:gerada_pela_familia_v7_sob_nome_colidente |

## Conciliação nominal das famílias (132)

- **certificada (hash válido): 115**
- **sem certificação válida — invalidada_hash: 3** → elasticidade_preco, prob_urna, somase_planilha
- **sem certificação válida — nao_registrada: 14** → amortizacao_price, cache_amat, cadeia_energia, emv_risco, enderecamento_memoria, multiplicador_monetario, orcamento_poupanca, paginacao, regressao_reta, rendimento_reacao, round_robin, sql_filtro_agregacao, sub_redes_cidr, tabela_periodica_grupo
