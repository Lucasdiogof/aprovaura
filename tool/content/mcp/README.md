# MCPs gratuitos de ENEM e legislação (instalados, NÃO registrados)

Instalados em venv isolado (`mcp/venv`, ignorado pelo git), versões fixas em `requirements.lock.txt`:
- `leis-mcp==0.3.0` (MIT): 4 ferramentas (buscar_norma, ler_artigo, buscar_texto, listar_normas). Índice em `mcp/leis_home` (333 MB, ignorado), acervo ctresb/leis no commit `c9f21b4`. Uso determinístico via CLI: `legis/cache.py` (cache versionado por norma/artigo; nível de evidência `espelho_versionado`).
- `enem-mcp==1.0.0` (MIT): 12 ferramentas, dados do enem.dev. Licença dos enunciados INCERTA: só referência/estudo, nunca catálogo comercial.

Revisão de segurança (código lido em 27/11): sem eval/exec/pickle/telemetria; rede só para api.enem.dev, enem.dev, github.com/ctresb/leis, raw.githubusercontent.com, legis.senado.leg.br e normas.leg.br; `leis-mcp` usa `git` por subprocess (comandos fixos). Não instalados: brlaw_mcp_server (evasão de bot), passoai.app (serviço de terceiro), br-eli-mcp (sem demanda).
Decisão de custo: NÃO estão no `.mcp.json` para não carregar ferramentas no contexto de todos os agentes (custo fixo por agente). Se um agente precisar, usa o CLI (`leis-mcp read ...`) ou `legis/cache.py`. Para registrar no Claude Code, em sessão própria:
`claude mcp add leis -s local -e LEIS_MCP_HOME=<abs>/mcp/leis_home -e LEIS_MCP_OFFLINE=1 -- <abs>/mcp/venv/Scripts/leis-mcp.exe serve`
