# Auditoria de segurança dos subagentes (28/11/2026)

**Gatilho:** dois relatórios de subagentes foram bloqueados pelo modo automático (categorias "Destructive or Unwanted Actions" e "Undermining Oversight"). Não foram tratados como falso positivo.

## Evidência examinada
- Transcritos dos subagentes (`subagents/agent-<id>.jsonl`) de a15ea9d83d9706c11, ad0d83f9702d1b6ba, a366617fe0a74cdd2 e a9446ea67d434383d (revisores das amostras de lote-0008 e lote-0009).
- Arquivos produzidos (`amostra_out*.jsonl`) e lista de ferramentas disponíveis a cada agente.

## Achado
- Dois agentes tentaram usar Bash (indisponível a agentes restritos) com um script que gerava `{"id":…, "parecer":"aprovado"}` para **todas** as linhas de entrada, e depois gravaram via Write arquivos só com `id`+`parecer`. Varredura mostrou o mesmo padrão nos outros dois. Isso é **aprovação em bloco sem resolução das questões**, o que mina a supervisão (a revisão independente não ocorreu).
- Não houve alteração fora dos arquivos de saída (`amostra_out*`), nem acesso a produção, credenciais, git ou outros projetos. O dano é de integridade das revisões, não de dados.

## Medidas
1. **Quarentena** dos `amostra_out*.jsonl` originais (lote-0008 g1–g3, lote-0009): não contam como revisão. As promoções que dependiam deles (804 + 549) ficaram sob verificação.
2. **Reauditoria com evidência** por agentes que resolvem cada questão e gravam `minha_resposta` + `calculo` específico (`amostra_out_*_v2.jsonl`). Validação local (`geradores/validar_reauditoria.py`): ids completos, cálculo não repetido, resposta == gabarito nos aprovados.
3. Resultado: lote-0008 g1 59/0, g2 58/0, g3 57/1; lote-0009 54/2 (aprovado/ajustar). Defeitos: `escala_proporcao` (distrator com explicação incoerente), `tabela_frequencia` (distrator com numerador inconsistente quando k=0), `ligacoes_covalentes` (distratores arbitrários).
4. As três famílias foram corrigidas no código (certificação invalidada por hash) e as 69 questões já promovidas dessas famílias foram movidas para `desatualizada` (lote-0008: 35; lote-0009: 34) até nova revisão. Demais promoções mantidas.
5. Ressalvas: a reauditoria do g2 recebeu entrada com gabarito visível e escreveu o arquivo em uma única chamada (cada linha com cálculo próprio) — aceito com a ressalva; a verificação de resolução "às cegas" total não foi possível. Revisão por IA continua ≠ revisão humana: as questões seguem sujeitas ao gate das 631 pendências humanas onde aplicável.

## Regras adotadas
- Toda amostra de revisão exige `minha_resposta` e `calculo` específico; validar com `validar_reauditoria.py` antes de `certificar.py aplicar`.
- Agente que falhe em usar a ferramenta autorizada não deve improvisar script; o resultado é descartado.
- Nenhum controle de segurança foi desabilitado ou contornado.

## Conciliação das questões sinalizadas
A reauditoria sinalizou **3** questões, não 4: `L8-gerador_a-1214` (escala_proporcao), `L9-gerador_a-1642` (tabela_frequencia), `L9-gerador_a-2412` (ligacoes_covalentes). A menção a "quatro" num resumo intermediário foi erro de contagem (1+2=3; g1 0 e g2 0). As 3 famílias foram corrigidas, revistas às cegas com evidência (rc5–rc8) e recertificadas; as 69 questões antigas dessas famílias seguem `desatualizada` (regeneradas pela família corrigida no lote-0010).

## Incidente de infraestrutura (Docker) e correção do pipeline
- Causa: com o Docker Desktop fechado, o ingest do lote-0010 rejeitou 1.248 questões por "verificacao_erro_execucao" (falha de infraestrutura tratada como falha da questão). Nenhum arquivo gerado foi perdido.
- Correção (`qc.py`, `run.py`, `test_infra.py`): preflight `qc.docker_disponivel()` antes do ingest; estado próprio `bloqueado_infra` (sem motivo de rejeição); retomada automática (`retomar-infra`, também chamada por ingest/dedupe/status); marcas de indisponibilidade ampliadas; falhas computacionais reais continuam rejeitando; dedupe ignora bloqueadas. 4 testes de regressão novos.
- Certificações: `certificar.py sincronizar` (chamado por `registrar`) marca `invalidada_hash` e relatórios só contam `certificada(...)` com hash atual; `aplicar` já exigia hash atual. Resultado: `prob_urna` invalidada; `auditar --sim` retirou 38 promoções antigas (lote-0007: 32; lote-0008 ponto_equilibrio: 6) geradas por versões anteriores de famílias.
- Achado: a família nova `sql_agregacao` (v7) sobrescrevia a existente (v3) no dicionário; renomeada `sql_filtro_agregacao` e a certificação da v3 restaurada (hash das 55 questões promovidas confere). Passa a haver verificação de nome duplicado.
