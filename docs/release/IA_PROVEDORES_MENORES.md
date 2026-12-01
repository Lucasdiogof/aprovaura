> **HISTÓRICO / OBSOLETO** — fluxo de idade e responsável removido na 1.3.1 (ver SIMPLIFICACAO_1_3_1.md). Não implementar.

# IA da redação: provedores x adultos x menores (termos oficiais verificados em 01/12/2026)

> Não é parecer jurídico. Leitura automática das páginas oficiais (parafraseada, citações curtas). **Regra de conclusão**: "comprovado" = há texto oficial que sustenta; "não comprovado" = ausência de proibição **não é prova** de adequação. IA para menores continua **NÃO ativada** por este trabalho. Complementa `IA_REDACAO_MENORES.md`.

## 1. Fontes consultadas (acesso em 01/12/2026)

| Provedor | Documento | URL | Data do documento |
|---|---|---|---|
| Groq | Services Agreement | https://console.groq.com/docs/legal/services-agreement | "Last Modified: June 22, 2026" |
| Groq | Your Data | https://console.groq.com/docs/your-data | sem data na página |
| Groq | Customer DPA | https://console.groq.com/docs/legal/customer-data-processing-addendum | vigência 15/10/2025 |
| Cloudflare | Workers AI, Data usage | https://developers.cloudflare.com/workers-ai/platform/data-usage/ | sem data na página |
| Cloudflare | AI Gateway, Logging | https://developers.cloudflare.com/ai-gateway/observability/logging/ | sem data na página |
| Cloudflare | Self-Serve Subscription Agreement | https://www.cloudflare.com/terms/ | atualizado 12/09/2025 |
| Cloudflare | Customer DPA | https://www.cloudflare.com/cloudflare-customer-dpa/ | versão 6.4, vigência 03/04/2026 |

## 2. O que os documentos dizem

### Groq (inferência por API: `openai/gpt-oss-120b`)
- **Menores / uso em app com usuários menores**: o contrato exige que o cliente tenha 18+ (§2) e que o serviço não seja de consumo; se a aplicação do cliente é "dirigida a ou provavelmente acessada por" menores, o cliente é o único responsável pelo cumprimento das leis aplicáveis e pela coleta de dados deles (§6.3). Cliente obtém consentimentos e avisos necessários (§6.2). **Não há proibição expressa de usuários finais menores nem exigência expressa de consentimento parental; também não há mecanismo de verificação de idade do usuário final.** COPPA e outras leis de menores não são citadas. O DPA também não menciona crianças.
- **Treinamento**: o contrato proíbe a Groq de usar entradas e saídas para treinar ou ajustar modelos sem permissão/instrução do cliente (§4.2). A página "Your Data" não trata de treinamento.
- **Retenção**: por padrão a Groq "não retém dados do cliente para requisições de inferência"; mantém sempre metadados de uso (sem entradas/saídas); entradas/saídas registradas temporariamente para confiabilidade/abuso ficam até **30 dias**. **Zero Data Retention (ZDR)**: a página diz que "todos os clientes podem ativar" em Data Controls do GroqCloud (global ou por recurso), desativa o acesso da Groq a entradas/saídas para confiabilidade e abuso e desliga recursos que dependem de dados armazenados (batch, fine-tuning). O contrato fala em clientes "elegíveis" (§4.2); a página "Your Data" é mais ampla. Custo: a página não cita preço; **não há indicação de cobrança**.
- **Transferência internacional**: dados em buckets do Google Cloud nos EUA; SCCs entre terceiros países e EUA. O DPA incorpora SCCs da UE (módulos 2 e 3), adendo do Reino Unido, adaptação suíça e cláusulas do Reino da Arábia Saudita. **LGPD/Brasil não é mencionada.** Suboperadores com autorização geral e 15 dias de aviso (trust.groq.com/subprocessors).
- Exclusão após término do contrato: até 30 dias (contrato §11.5); pedido de exclusão no DPA: até 180 dias.

### Cloudflare Workers AI (`@cf/meta/llama-3.3-70b-instruct-fp8-fast`)
- **Menores**: Self-Serve Agreement sem idade mínima e sem regras sobre usuários finais menores; cliente cumpre "todas as leis" e decide se o uso atende suas obrigações (§7.1). **COPPA e crianças não são citadas**. DPA também não trata de crianças.
- **Treinamento**: "A Cloudflare não usa Customer Content processado pelo Workers AI para treinar modelos de IA." (frase da página oficial).
- **Retenção**: na inferência padrão, entradas e saídas não são retidas depois que deixam de ser necessárias para processar e responder; metadados operacionais (modelo, hora, tokens, latência) podem ser retidos e não incluem conteúdo. Há armazenamento quando se usa R2/KV/Durable Objects/Vectorize ou **quando se liga logging ou cache no AI Gateway**.
- **AI Gateway**: logs vêm **ligados por padrão por gateway** (prompt, resposta, provedor, tokens, custo); desligar no painel (AI Gateway > Settings > Logs) ou por requisição (`cf-aig-collect-log: false`, `cf-aig-collect-log-payload: false`). Prazos de retenção e limite do plano gratuito não constam nessa página (gateways criados a partir de 24/09/2026 seguem o Workers Logs). **O código do AprovaAura chama `https://api.cloudflare.com/client/v4/accounts/{id}/ai/run/{modelo}` diretamente (`supabase/functions/_shared/essay_ai/providers.ts`), sem AI Gateway** (verificado no repositório em 01/12/2026).
- **Regiões**: a página de dados não cita regiões. **Transferência**: DPA com SCCs da UE/Reino Unido/Suíça, Data Privacy Framework (UE-EUA, UK, Suíça) e Global CBPR/PRP; **LGPD/Brasil não é mencionada**.
- Modelos de terceiros têm licenças próprias (Llama 3.3 Community License e AUP: proíbem exploração de crianças e não definem idade mínima do usuário final; **atribuição "Built with Llama": não confirmada**).

## 3. Verificação nos painéis (somente leitura; nada habilitado)

| Item | Resultado |
|---|---|
| Groq Console > Data Controls (ZDR) | **Não verificado**: o navegador não tem sessão ativa no GroqCloud (a página pede login por Google/GitHub/SSO/e-mail). Entrar exigiria credenciais/OAuth do dono; não foi feito. **Nada habilitado.** A chave de API (vault `groq.aprovaura.production.api-key`) é de inferência e não altera Data Controls. |
| Cloudflare Dashboard (AI Gateway, logs, observabilidade) | **Não verificado no painel**: sessão não ativa (login por SSO). Por API com o token existente (`CLOUDFLARE_AI_TOKEN`, escopo Workers AI): `GET /user/tokens/verify` = ativo; Workers AI responde (listagem de modelos OK); `GET /accounts/{id}/ai-gateway/gateways` = "Authentication error" (o token não tem permissão de AI Gateway; **não foi ampliado**). Conclusão sobre gateways: **indeterminada pelo painel; irrelevante para o AprovaAura enquanto o código chamar a API direta**. Nada alterado em nenhum projeto. |
| Evidência | Sem credenciais nem segredos nesta página; consultas por vault injetadas em variáveis de ambiente do processo, nada impresso. |

## 4. Conclusão por provedor x faixa

| Provedor | Adulto | Menor (com autorização do responsável) | Observação |
|---|---|---|---|
| **Groq** | **Comprovado** para o uso proposto: sem treino por contrato, sem retenção de inferência por padrão, logs temporários até 30 dias, termos permitem apps de terceiros. Risco residual: sem cláusula LGPD | **Não comprovado.** Sem vedação nem exigência expressa; a Groq transfere ao cliente a responsabilidade (§6.3). Documento não afirma nada sobre adequação para menores, nem sobre consentimento parental. Mitigação do app: autorização do responsável, envio sem identificadores, ZDR (se o dono ativar) | Não ativar para menores até o dono decidir aceitar o risco ou obter parecer jurídico |
| **Cloudflare Workers AI** | **Comprovado** para o uso proposto: sem treino com o conteúdo, sem retenção na inferência padrão (sem AI Gateway no código) | **Não comprovado.** Termos silentes sobre menores; cliente responde pelo cumprimento legal | Idem |
| **Google Gemini (gratuito)** | **Não comprovado** e **desligado** (usa conteúdo para melhorar produtos; exige 18+) | **Proibido pelos termos do plano gratuito** (aplicação direcionada/provável uso por menores de 18); jamais ligar para menores | Mantido `enabled=false` |

**Efeito prático**: o gate já implementado (`essay_ai_allowed_for_user`) mantém menores sem IA sem autorização do responsável. Mesmo com autorização, a conclusão "não comprovado" para os provedores é uma **decisão de risco do dono**: a autorização do responsável é o instrumento do app (LGPD art. 14), mas não transforma a ausência de proibição dos provedores em comprovação. Fica documentado aqui para que a Política de Privacidade não afirme que os provedores "aprovam" menores (ela só descreve o que consultamos).

## 5. Pendências do dono (nenhuma exige custo)

1. Groq: entrar em console.groq.com > Settings > Data Controls e ativar ZDR (conferir se o seletor aparece e se não cobra); registrar a data. Depois resolver o marcador `CONDICIONAL-ZDR` nos textos legais. Ativar ZDR desliga recursos de armazenamento (batch, fine-tuning), que o app não usa.
2. Cloudflare: em dash.cloudflare.com > AI > AI Gateway, conferir se existe algum gateway usado pelo AprovaAura (não deve) e, se existir, desligar logs; o código não depende disso.
3. Decidir a política final de IA para menores (autorização do responsável basta?) e, se quiser, buscar parecer jurídico sobre LGPD art. 14, art. 33 e transferência para provedores sem cláusula Brasil (`IA_REDACAO_MENORES.md`, pendência 3).
4. Reler as páginas citadas antes de qualquer afirmação pública: termos mudam (Services Agreement foi atualizado em 22/06/2026; DPA da Cloudflare em 03/04/2026).
