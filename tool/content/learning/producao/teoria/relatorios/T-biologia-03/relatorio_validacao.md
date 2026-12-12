# Relatório de validação de lote

- Contrato suportado: 1.1.0
- Arquivos: 1; registros: 28
- **Erros: 1**; avisos: 0

## Por código

| Código | Erros | Avisos |
|---|---|---|
| `MD_TITULO_FORA_PADRAO` | 1 | 0 |

## Problemas

| Sev. | Arquivo | Registro | Campo | Código | Motivo |
|---|---|---|---|---|---|
| erro | lotes/T-biologia-03.json | TB03-biologia-0020 | `$.body_md` | `MD_TITULO_FORA_PADRAO` | cabecalho fora do padrao (so ##/### com espaco; flashcard sem cabecalhos): '#### Monocotiledôneas e eudicotiledôneas' |
