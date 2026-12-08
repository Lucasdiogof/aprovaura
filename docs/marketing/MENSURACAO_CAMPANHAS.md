# AprovAura — Mensuração agregada de campanhas (sem SDK de anúncios)

Implementada em 07/12/2026. Nada é enviado à Meta. Sem ID de publicidade, sem ID de clique individual, sem fingerprinting.

## O que mede
Por campanha / conjunto / criativo (identificadores genéricos): instalações atribuídas (primeira abertura), cadastros, primeira questão, 10 questões ("estudante ativo"), primeira sessão de estudo, retenção D1/D7/D30 e custo por instalação, cadastro e estudante ativo.

## Como funciona
1. O anúncio leva à Play com `referrer=utm_source%3Dmeta%26utm_medium%3Dpaid%26utm_campaign%3D<campanha>%26utm_content%3D<conjunto>%26utm_term%3D<criativo>` (ids `[a-z0-9_-]`, até 40 caracteres).
2. Na primeira abertura, o app (Android) lê o Play Install Referrer uma única vez. Se `utm_source=meta` e o formato é válido, gera um token UUID aleatório no aparelho e chama `record_campaign_install`. Instalação orgânica ou fora do padrão: nada é gravado.
3. Marcos (`signup`, `first_question`, `ten_questions`, `first_session`) são enviados uma vez por instalação via `record_campaign_event`. D1/D7/D30 são calculados no servidor por `record_campaign_active` (app aberto exatamente N dias depois).
4. As chamadas usam só a chave pública, sem sessão do estudante; o token nunca é gravado junto de user_id/e-mail. Só datas (America/Sao_Paulo).
5. Falha de rede: fila local (até 20) reenviada na próxima abertura.

Código: `lib/core/attribution/campaign_attribution.dart`; banco: `supabase/migrations/20270108000100_campaign_attribution.sql`; testes: `test/core/attribution/`, `supabase/tests/local/test_campaign_attribution.sql`.

## Segurança e abuso (revisada em 08/12/2026)
- Tabelas fechadas (RLS + revogação); só 3 RPCs `SECURITY DEFINER` (`search_path=''`) abertas a anon. Sem leitura nem escrita direta.
- Campanha precisa estar em `campaign_registry` e ativa; teto diário de instalações (`daily_cap`); chaves primárias tornam tudo idempotente.
- Relatórios `campaign_report` / `campaign_costs`: somente service_role. Painel: RPCs `admin_campaign_report` e `admin_save_campaign_metrics` (só `require_admin()`, com `audit_event`), tela em `/partners/campaigns` do portal.
- Gate comercial: produção tem `app_pre_request` com cobrança e verificação de e-mail ligadas; a migration `20270108000200_campaign_attribution_gate.sql` libera as 3 RPCs para anon (testada localmente; o resto segue barrado).
- Desempenho/custo: índices por (campaign, install_day) e install_day; contagem do teto diário por índice; limpeza oportunista (2% das chamadas) apaga instalações com mais de 180 dias (eventos saem em cascata). Volume previsto (centenas/dia) é desprezível; sem custo extra.
- **Token = dado pseudônimo, não anônimo.** Finalidade única: medir campanha de forma agregada; retenção 180 dias; sem ligação a user_id/e-mail; sem perfilamento.

## Registros de teste
Usar campanha de teste própria (ex.: `apvtest`, label "TESTE - remover") e tokens com prefixo identificável; remover depois com `delete from campaign_installs where campaign='apvtest'` (eventos em cascata), `delete from campaign_metrics where campaign='apvtest'` e `delete from campaign_registry where campaign='apvtest'`. Nunca usar `apv01` para testes.

## Data Safety / política (proposta, não aplicada)
- Play Data Safety: declarar "Interações com o app" e "Outros IDs/IDs do dispositivo ou outros" (token aleatório por instalação), finalidade "Análise", não compartilhado com terceiros, coleta não opcional apenas para quem chegou por anúncio.
- Política de privacidade: parágrafo informando medição agregada de campanhas pelo Play Install Referrer, token aleatório por instalação, retenção de 180 dias, sem vínculo com a conta. Texto para revisão do dono antes de publicar.
- Teste ponta a ponta do Install Referrer real exige faixa de teste da Play (o link `referrer=` só é entregue pela loja); cobertos em teste unitário: parâmetros do link, orgânico, reinstalação, falhas de rede/leitura, fila offline.

## Limites (leitura honesta dos números)
- Só Android com Play Install Referrer; iOS não é atribuído.
- Anon pode ser inflado por quem conhecer a chave pública e uma campanha registrada; mitigado por registro/teto, não eliminado.
- Reinstalar gera nova instalação; a Play só entrega referrer em instalações vindas do clique.
- Retenção é "aberto exatamente no dia N"; subestima.
- Quem controla banco e logs de rede poderia correlacionar por proximidade de tempo.
- A Meta otimiza por cliques/tráfego, não por eventos do app; custos por cadastro/ativo são calculados aqui.

## Operação
- Registrar campanha (service_role, só com autorização): `insert into campaign_registry (campaign,label,daily_cap) values ('apv01','Tráfego Play jan/2027',3000);`
- Investimento/impressões/cliques por criativo e dia: pelo portal (`/partners/campaigns`) ou `insert into campaign_metrics ... on conflict (campaign,creative,day) do update ...`.
- Ler: `select * from campaign_costs; select * from campaign_report;`
- Em 08/12/2026: migrations 20270108000100 e 20270108000200 **aplicadas em produção** (projeto cesuqfgrtcitatxvokez, ensaio com ROLLBACK antes) e campanha `apv01` registrada (teto 3000/dia); testes de produção feitos com `apvtest` e removidos. A medição só funciona após o app 1.4.0 chegar à Play.
- Retenção: limpeza oportunista ativa; `20270108000300_campaign_retention_cron.sql` (pg_cron diário) preparada, NÃO aplicada.
- **Alimentação do painel:** instalações, cadastros, ativos e retenção são **automáticos** (vêm do app). Investimento, impressões e cliques são **manuais**: lançados na página Campanhas do portal (por criativo e dia, a partir do Gerenciador de Anúncios). Não há integração automática com a API da Meta (exigiria app/token Meta e foi evitada). Sem lançamento, o painel mostra "—", não zero.
