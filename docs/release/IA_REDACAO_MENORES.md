> **HISTÓRICO / OBSOLETO** — fluxo de idade e responsável removido na 1.3.1 (ver SIMPLIFICACAO_1_3_1.md). Não implementar.

# Correção de redação por IA e menores de idade

> Atualização 01/12/2026 (2): termos oficiais de Groq e Cloudflare relidos e conclusões por provedor x faixa (comprovado / não comprovado) em `IA_PROVEDORES_MENORES.md`. Fatos novos: Groq Services Agreement atualizado em 22/06/2026; DPA da Groq vigente desde 15/10/2025, sem cláusula LGPD; ZDR descrito como ativável por "todos os clientes" em Data Controls (estado na conta NÃO verificado: sem sessão no painel); Cloudflare DPA versão 6.4 (03/04/2026), Self-Serve Agreement de 12/09/2025; AI Gateway tem logs ligados por padrão, mas o código chama a API direta do Workers AI (sem Gateway). Para menores, nenhum provedor tem conclusão "comprovada".

Estado: **correção por IA continua DESATIVADA** (`ESSAY_AI_PROVIDER=disabled`; todos os provedores nascem `enabled=false` em `essay_ai_providers`). Este documento registra a pesquisa (2026-12-01), a matriz de decisão e o que foi implementado. Não é parecer jurídico.

## Decisão do dono (premissas)

- A correção automática é importante: **não** remover de menores de forma indiscriminada.
- Sem limite diário (migration 20270104000100): uma correção em voo por usuário + `commercial_config.essay_min_interval_seconds` (padrão 20 s). `essay_daily_limit` ficou só como coluna legada.
- Desativada por flag até os requisitos abaixo estarem cumpridos.
- Minimizar dados enviados; sem identificadores junto da redação.
- Denúncia de correção inadequada dentro do app, simples, sem serviço pago.

## O que o projeto realmente usa

| Provedor | Modelo (padrão no banco) | Chave | Estado |
|---|---|---|---|
| Groq | `openai/gpt-oss-120b` | `GROQ_API_KEY` | existe, `enabled=false`, prioridade 1 |
| Cloudflare Workers AI | `@cf/meta/llama-3.3-70b-instruct-fp8-fast` | `CLOUDFLARE_AI_TOKEN`, `CLOUDFLARE_ACCOUNT_ID` | existe, `enabled=false`, prioridade 2 |
| Google Gemini (gratuito) | `gemini-3.8-flash` | `GEMINI_API_KEY` | existe, `enabled=false`, prioridade 3 |

Alternativas sem custo adicional já implementadas: os três acima (fallback automático na ordem do banco). Nada novo foi adicionado.

## Pesquisa em fontes oficiais (consulta de 2026-12-01)

Resumos por leitura automática; parafraseados; reler a fonte antes de citar. Itens sem confirmação estão marcados.

**Groq** (desenvolvedor contrata; usuário final é do AprovaAura)
- Services Agreement (https://console.groq.com/docs/legal/services-agreement): cliente precisa ter 18+ (§2). Se a aplicação do cliente é direcionada a menores ou provavelmente acessada por eles, o cliente responde sozinho pelo cumprimento das leis sobre menores e coleta de dados (§6.3(d)). Cliente responde pelos end users (§3.2), obtém consentimentos e avisos (§6.2). Não há proibição expressa de end users menores nem exigência expressa de consentimento parental. Sem treino com Inputs/Outputs, salvo permissão ou instrução do cliente (§4.2).
- Dados (https://console.groq.com/docs/your-data): inferência não é retida por padrão; logs temporários de até 30 dias para confiabilidade/abuso (opt-out em Data Controls); Zero Data Retention ativável pelo cliente; dados em buckets Google Cloud nos EUA.
- DPA (https://console.groq.com/docs/legal/customer-data-processing-addendum): SCCs da UE, UK Addendum, Suíça; **sem cláusula específica para o Brasil** [NÃO CONFIRMADO se existe outra]; não menciona crianças.
- AI Policy (https://console.groq.com/docs/legal/ai-policy): proíbe exploração infantil e usos ilegais; não trata de idade de end users.
- Privacy Policy (https://groq.com/privacy-policy): serviços não direcionados a menores de 18 (refere-se ao uso dos serviços da Groq, não à aplicação do cliente).
- gpt-oss: usage policy do repositório oficial pede uso conforme a lei; licença Apache 2.0 [NÃO CONFIRMADO o texto lido].

**Cloudflare Workers AI**
- Data usage (https://developers.cloudflare.com/workers-ai/platform/data-usage/): não usa Customer Content para treinar modelos; inferência padrão sem recursos com estado não retém entradas/saídas; há retenção só com AI Gateway (logs/cache), R2, KV, Durable Objects etc. (**o projeto chama a API REST direta, sem esses recursos**).
- Self-Serve Agreement (https://www.cloudflare.com/terms/) e DPA (https://www.cloudflare.com/cloudflare-customer-dpa/): sem regras sobre idade/menores; cliente responde pelo conteúdo e pelos direitos; transferências por DPF, SCCs e CBPR; **sem cláusula específica para o Brasil** [NÃO CONFIRMADO].
- Llama 3.3 Community License e AUP (https://dev.meta.ai/llama/llama3_3/license, .../use-policy): proíbe exploração de crianças; exige divulgar perigos conhecidos do sistema de IA a usuários; não define idade mínima de end users. Exigência de atribuição "Built with Llama" para o AprovaAura [NÃO CONFIRMADO].

**Google Gemini API, plano gratuito** (https://aistudio.google.com/docs/terms)
- Unpaid Services: Google pode usar prompts/respostas para melhorar produtos, com revisão humana possível; exige 18+ e **proíbe uso em aplicação direcionada a menores de 18 ou provavelmente usada por eles**. Retenção e transferência [NÃO CONFIRMADO].

**Lojas**
- Google Play, conteúdo gerado por IA (https://support.google.com/googleplay/android-developer/answer/13985936): apps que geram conteúdo por IA devem permitir reportar/sinalizar conteúdo ofensivo **sem sair do app** e usar os relatos para melhorar filtros. Se correção de redação se enquadra [NÃO CONFIRMADO]; implementar a denúncia cobre o requisito de qualquer forma.
- Google Play UGC (answer/9876937): exige denúncia in-app quando há conteúdo de usuário exibido a outros; aplicabilidade aqui ambígua (a redação não é exibida a terceiros).
- Google Play Families (answer/9893335): só se o público-alvo declarado incluir crianças (verificar a declaração no Play Console).
- Apple (https://developer.apple.com/app-store/review/guidelines/): 1.2 cita "AI content creation apps" entre os apps com conteúdo gerado/de usuário: filtro, **denúncia com resposta em tempo hábil**, bloqueio de abusadores e contato publicado; 5.1.2(i): divulgar para onde vão os dados, incluindo IA de terceiros, e obter permissão explícita antes de compartilhar dados pessoais; 5.1.4: cuidado com dados de crianças. Leitura parcial do documento [NÃO CONFIRMADO o restante].

**Lei brasileira**
- LGPD art. 14 (https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm): tratamento de dados de crianças e adolescentes no melhor interesse; para crianças (<12), consentimento específico e em destaque de um dos pais/responsável. Arts. 33 e 34: transferência internacional só nas hipóteses do art. 33 (país adequado, cláusulas contratuais/padrão, normas corporativas, selos, autorização da ANPD, consentimento específico). Art. 39: operador segue instruções do controlador.
- Enunciado CD/ANPD nº 1/2023: dados de crianças e adolescentes podem usar as bases dos arts. 7 e 11 se observado o melhor interesse [fonte secundária; texto oficial NÃO CONFIRMADO].
- Resolução CD/ANPD nº 19/2024: cláusulas-padrão para transferência internacional, prazo de adequação encerrado em 23/08/2025 [fonte secundária; NÃO CONFIRMADO no texto oficial].
- ECA Digital (Lei 15.211/2025): em vigor desde 17/03/2026 segundo imprensa; exige verificação de idade confiável e mecanismos de supervisão parental [fonte secundária; texto oficial, decreto e aplicabilidade ao AprovaAura NÃO CONFIRMADOS].

## Matriz provedor x exigência x situação x decisão

| Provedor | Exigência relevante | Situação | Decisão |
|---|---|---|---|
| Groq | Dev 18+; responsabilidade por menores é do dev (§6.3(d)); sem treino; sem retenção por padrão; sem cláusula Brasil | Compatível com menores **na medida em que o dev cumpre** LGPD art. 14/33; não há vedação expressa | **Menores só com autorização do responsável**; ativar ZDR em Data Controls antes de ligar; adultos livres |
| Cloudflare Workers AI | Sem treino; sem retenção na inferência simples; sem regra de idade; Llama AUP; sem cláusula Brasil | Idem Groq; sem vedação a menores | **Menores só com autorização do responsável**; não usar AI Gateway/logs; adultos livres |
| Gemini gratuito | 18+, proíbe app provavelmente usado por menores, usa dados para melhorar produtos | **Incompatível** com menores e com qualquer dado pessoal | **Só adultos de fato; mantido desligado**. Hoje não há como garantir "só adultos" para o app inteiro: ligar apenas se houver verificação de idade confiável ou plano pago (fora do escopo, sem custo extra) |

Regra operacional (backend): a função `essay_ai_allowed_for_user(uid)` decide ANTES de cota, plano e envio. Adulto: permitido. Menor: só com autorização válida do responsável. Idade desconhecida: NÃO libera (precisa informar faixa/data); menor de 18 só com autorização do responsável no escopo `ai` (`age_policy.ai_guardian_below`, padrão 18, configurável); Gemini só para adulto. Gate atual: `essay_ai_gate` (ver `BACKEND_1_3_1.md`; este parágrafo substitui as descrições anteriores de `_essay_ai_age_info`). O Gemini continua `enabled=false`; se o dono o ligar, a regra acima não o distingue por idade (ver "Depende do dono").

## O que foi implementado

1. **Gate no backend**: migration `20270102000100_essay_ai_minors_gate_and_reports.sql`.
   - `essay_ai_allowed_for_user(p_user uuid) -> boolean`, `service_role` apenas, fail-closed para usuário nulo.
   - Ponto de integração: `_essay_ai_age_info(p_user) -> (is_minor, guardian_authorized)`. INTEGRADA ao cadastro assistido na 1.3.1: lê `user_birth`, `age_policy` e `guardian_grants`. Menor com data: autorizado se o responsável concedeu o escopo `use` ou se a idade já passou de `use_guardian_below` (16). Sem data mas com faixa declarada: faixa de menor bloqueia; `adult` libera. Sem nenhum dado: idade desconhecida (permitida, conta antiga), exceto se a política de corte (`unknown_blocked_since`) barraria a conta por falta de data (aí bloqueia, fail-closed).
   - `evaluate-essay` consulta o gate logo após autenticar e antes de cota/plano/envio: `403 {reason:"not_allowed"}` quando recusado; erro de consulta => `503` (fail-closed). O app mostra mensagem neutra (nova falha `notAllowed`), a redação continua salva e **nenhuma cota é debitada**.
2. **Minimização**: o prompt usa lista branca (`tema`, `proposta`, `textos motivadores`, `redação`); cabeçalhos ao provedor são só `Content-Type`, `Authorization` e `x-goog-api-key`; os adaptadores não enviam `user`, `metadata`, `safety_identifier` nem IP. Teste Deno novo (`essay_ai_test.ts`) falha se `user_id`, e-mail, `submission_id` ou IP aparecerem no corpo, na URL ou em cabeçalho extra, mesmo se o RPC devolver colunas extras. Logs: só código do motivo e contagens (inalterado); `essay_ai_usage` guarda só agregados.
3. **Denúncia in-app**: tabela `essay_correction_reports` (sem acesso direto; 1 por avaliação por `unique(evaluation_id)`; teto de 10/dia por usuário), RPCs `report_essay_correction`, `get_essay_correction_report_status` (dono), `admin_list_essay_correction_reports` e `admin_update_essay_correction_report` (admin, auditada via `audit_event`; a lista traz provedor/modelo/prompt/nota, **sem o texto da redação**). UI: botão "Denunciar esta correção" no resultado, motivos (incorreta/ofensiva/inadequada/outro), texto opcional até 500 caracteres, confirmação de recebimento; pt/en/es. Atender denúncias: ver abaixo.
4. **Limite 3/dia** preservado (nenhuma alteração em `start_essay_evaluation`). **Flag de IA continua desativada.**

### Triagem administrativa das denúncias (sem portal novo)

Como admin autenticado: `select * from admin_list_essay_correction_reports('open', 50);` e `select admin_update_essay_correction_report('<id>', 'resolved', 'nota da resolução');` (status: `open`, `reviewing`, `resolved`, `dismissed`). Uma tela no portal admin não foi criada (fora do custo mínimo). Prazo de resposta recomendado para a Apple 1.2: definir e publicar contato de suporte.

## Limitações

- O gate vale tanto quanto o dado de idade: contas antigas que ainda não informaram a data (o app 1.3.1 pede no próximo login) seguem como idade desconhecida (permitida). Ligue a IA só depois de ativar `unknown_blocked_since` e de a maior parte das contas ter informado a data.
- Gemini não é separado por idade no gate; mantê-lo desligado.
- Contas legadas sem data de nascimento são tratadas como adultas pelo gate (escolha explícita para não quebrar usuários); alternativa mais conservadora é trocar `return true` por `false` na função quando idade desconhecida, ao custo de bloquear todos até informarem a idade.
- Verificação de idade "confiável" do ECA Digital não é resolvida aqui.

## Depende do dono / antes de ligar a IA

1. ~~Integrar `_essay_ai_age_info`~~ (feito na 1.3.1). Confirmar a política para idade desconhecida (permitida para conta antiga; trocar por bloqueio é uma linha em `_essay_ai_age_info`) e o limiar 16 para 16–17 sem autorização.
2. Groq: ativar Zero Data Retention em Data Controls; Cloudflare: confirmar que não há AI Gateway/log na conta (o código não usa o Gateway; verificação no painel pendente: sem sessão).
3. Validar com assessoria jurídica: base legal e consentimento do responsável para menores (LGPD art. 14), transferência internacional (art. 33; sem cláusula Brasil identificada nos DPAs), aplicabilidade do ECA Digital, texto de privacidade (Apple 5.1.2(i)) e Data Safety do Google Play informando envio da redação a provedores de IA.
4. Declarar corretamente o público-alvo no Play Console (Families) e responder o questionário de IA/UGC.
5. Aplicar a migration `20270102000100` em produção e fazer deploy de `evaluate-essay` (nada foi publicado nem aplicado por este trabalho).
6. Atribuição "Built with Llama", se a assessoria entender aplicável.
