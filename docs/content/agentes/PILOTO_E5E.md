# E5e — `traduzir.py` e `vies.py` com 4 ou 5 alternativas (28/12/2026)

Sem banco, sem migration, sem push, sem rodar agente. `orq/fila.json`, `uso.jsonl`, registros e memória de tradução não foram alterados.

## O que mudou
- `tool/content/pipeline/traduzir.py` (tradução de **templates de famílias geradoras**, não de texto de aluno nem de redação; nenhum arquivo de redação/`p_locale` é tocado):
  - `trio` monta as alternativas pelo total real da questão (antes `range(4)` cortava a quinta).
  - `validar` compara o total das alternativas de EN/ES com o do PT (antes `!= 4`).
  - `preserve_option_order` acompanha as 3 línguas quando a questão o tem; a tradução só troca o texto de cada posição, nunca reordena.
- `tool/content/vies.py` (reescrita de alternativas do legado para reduzir o viés da correta mais longa):
  - `validar` exige que a proposta tenha o mesmo total de alternativas da questão original, 4 ou 5 (o total vem de `options`, ou de `alternativas_antes` no `merge-req`).
  - Alternativas repetidas contadas sobre o total; referência posicional detecta A–E; com `preserve_option_order` a referência posicional ("alternativa C") é legítima e não rejeita.
  - `merge` guarda `preserve_option_order` no registro quando a questão o tem; `merge-req` repassa as alternativas antigas para a validação.
- Hashes: `qc.content_hash` não foi tocado. Registros e a memória de tradução existentes continuam legíveis (chaves antigas inalteradas).
- Testes: `tool/content/api/test_e5e.py` (8; tradução e viés com 4 e 5 alternativas e ordem fixa).

## Validação
API: todos os testes OK (inclui os 8 novos); agentes: 12 OK; `py_compile` OK; pipeline: as mesmas 8 falhas de antes (`Sandbox` e `Calculo`, docker/sandbox indisponível).

## Limites
- Os dois scripts continuam operando só sobre o legado (`vies.py`, 4 alternativas) e sobre as famílias geradoras atuais (`traduzir.py`, 4 alternativas). O suporte a 5 está coberto por testes sintéticos, não por dados reais.
- `vies.blind_export` ainda lê `prompt` de `legacy_full.jsonl`: questões novas (medicina/ENADE) não passam por esse fluxo.
- A tradução das questões novas (ENADE em en/es) pertence ao Translation Engine, fora do escopo desta etapa.

## Pendências para liberar a E6
1. Lote real de medicina/ENADE (exige `orq/AUTORIZADO` do dono) e matriz de tópicos das 38 novas.
2. Migrar a fila (309 `esp-*`), `auditoria_agentes.py` e `test_agents.py`; autorização do dono para aposentar os 82.
