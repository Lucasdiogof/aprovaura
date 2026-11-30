# Status de teorias e trilhas (gerado por `pipeline/teoria_status.py`)

Fichas: **260**

| estado | fichas |
|---|---|
| aprovada_ia | 248 |
| revisada_lote_0001 (anterior) | 8 |
| corrigida_aguarda_nova_revisao_ia | 4 |

Requer revisão humana especializada: **97** fichas (IA não aprova conteúdo normativo). Sem parecer independente: 0.

Trilhas: **15** · status: {'revisada_ia_pendente_humana': 15} (revisão por IA; 5 trilhas de humanas sem lista de tópicos na matriz para conferir cobertura).

Fluxo: ficha → parecer IA → correção (arquivo `fichas_corrigidas_*`, original em `versoes/fichas_pre_correcao/`) → nova revisão IA → revisão humana onde indicado. Fontes a verificar: `revisao_humana/fila_documental.jsonl`.
