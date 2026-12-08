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

## Segurança e abuso
- Tabelas fechadas (RLS + revogação); só 3 RPCs `SECURITY DEFINER` (`search_path=''`) abertas a anon.
- Campanha precisa estar em `campaign_registry` e ativa; teto diário de instalações (`daily_cap`); chaves primárias tornam tudo idempotente (sem contadores duplicados).
- Relatórios `campaign_report` / `campaign_costs`: somente service_role.
- Nota: se a imposição comercial / verificação de e-mail do `app_pre_request` for ativada, incluir `/rpc/record_campaign_install`, `/rpc/record_campaign_event` e `/rpc/record_campaign_active` na lista permitida.

## Limites (leitura honesta dos números)
- Só Android com Play Install Referrer; iOS não é atribuído.
- Anon pode ser inflado por quem conhecer a chave pública e uma campanha registrada; mitigado por registro/teto, não eliminado (Play Integrity seria o reforço).
- Dedup por token por instalação: reinstalar gera nova instalação; a Play só entrega referrer em instalações vindas do clique.
- Retenção é "aberto exatamente no dia N", não "ativo até o dia N"; subestima.
- Quem controla banco e logs de rede poderia correlacionar por proximidade de tempo; por isso a origem não fica ligada à conta por desenho, mas não é anonimização absoluta.
- O token é um identificador pseudônimo por instalação: o dono/jurídico deve avaliar Data Safety (Play) e a política. Documentos legais não foram alterados.
- A Meta otimiza por cliques/tráfego, não por eventos do app; custo por cadastro/ativo é calculado aqui.

## Operação
- Registrar campanha (service_role, só com autorização): `insert into campaign_registry (campaign,label,daily_cap) values ('apv01','Tráfego Play jan/2027',3000);`
- Gasto diário: `insert into campaign_spend (campaign,day,amount_brl) values ('apv01','2027-01-10',20.00) on conflict (campaign,day) do update set amount_brl=excluded.amount_brl;`
- Ler: `select * from campaign_costs; select * from campaign_report;`
- A migration NÃO foi aplicada em produção; e a medição só funciona após o app novo ser publicado pelo dono.
