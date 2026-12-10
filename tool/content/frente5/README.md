# Frente 5 — scripts de promoção do staging e importação de traduções

Rodados em 10/12/2026 a partir de uma pasta de trabalho com `f5/out_*.json` (saídas dos agentes de auditoria, não versionadas).

- `db.py`: conexão ao Postgres de produção; a URL vem do cofre local (`vault.ps1`), nunca do repositório.
- `promo5.py <out_a,out_b> [go]`: promove ao banco os registros `aprovada_publicar` e `reclassificada_publicar` (questão, categorias e procedência `oficial_autorizada`) e grava o desfecho dos demais em `content_question_staging.reject_reason`. Sem `go` faz dry-run.
- `trimp5.py <out_trans>`: grava em `question_translations` as traduções decididas como `traduzir`.
