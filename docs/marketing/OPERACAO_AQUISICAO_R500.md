# AprovAura — Operação de aquisição (teto R$ 500) — 08/12/2026

Estado: **preparação**. Nada ativo, nenhum gasto, nenhuma forma de pagamento adicionada à conta AprovAura — Ads (`1023190433543878`). Sem credenciais neste arquivo. Complementa `META_ADS_PLANO_INICIAL.md` e `MENSURACAO_CAMPANHAS.md`.

## 1. Estratégia
- Canal único: Meta Ads (Instagram + Facebook, mesma campanha), Android, Brasil, tráfego direto para a Google Play. Sem Google Ads/TikTok/YouTube pagos, marketplaces ou checkout externo.
- Público A — ENEM/vestibulares, **18–24**. Público B — concursos, **25–45**. Idade mínima rígida (18 e 25) garante que nenhum anúncio pago é direcionado a menores. O máximo é só sugestão sob Advantage+ Audience (Meta); desligar exige API com justificativa e foi deixado como opção, não feito.
- Funil: anúncio → Play → instalação → cadastro → ativação (1ª questão / 10 questões / 1ª sessão) → trial de 72 h automático, sem cartão → paywall → assinatura (Play Billing) → renovação.

## 2. Orçamento (AprovAura = R$ 350 do teto global de R$ 500, rateio 70/10/10/10 definido em 08/12)
> Substitui a tabela abaixo (que usava R$ 500 só para o AprovAura): **R$ 210 validação (Meta, rascunho 52597199475100: as01 16–24 A+A off, as02 25–45) + R$ 70 otimização + R$ 70 reserva (só com autorização expressa)**. Destino dos anúncios: Google Play / App Store / versão web (sem Hotmart nem marketplaces). Tabela original mantida só como histórico.

| Bloco | Valor | Regra |
|---|---|---|
| Fase 1 (8 dias) | R$ 300 | A ENEM R$ 160 (~R$ 20/dia) · B Concursos R$ 140 (~R$ 17,50/dia) |
| Fase 2 | R$ 100 (~5 dias) | só após leitura da Fase 1; realoca para o que converter |
| Reserva | R$ 100 | **não gasta automaticamente**; só com autorização expressa |
| Anúncio R$ 140 anterior | **não soma** | rascunho antigo a descartar |

Controles: orçamento vitalício por campanha com datas, limite de gasto por conjunto, nenhum anúncio ativo sem sua autorização. Parada obrigatória: gasto acumulado ≥ R$ 150 sem nenhuma instalação atribuída, ou CPC > R$ 2,00 após R$ 60 gastos.

## 3. Estrutura da campanha (`apv01`)
Campanha de Tráfego (CBO vitalício) → 2 conjuntos (`as01` ENEM 18–24; `as02` Concursos 25–45; Brasil, pt, Android, posicionamentos Advantage+) → anúncios `cr01..cr04`.
Link: Play com `referrer=utm_source%3Dmeta%26utm_medium%3Dpaid%26utm_campaign%3Dapv01%26utm_content%3D<asXX>%26utm_term%3D<crXX>` (ids distintos por conjunto/anúncio). Botão: "Instalar agora".

## 4. Criativos (`docs/marketing/meta-ads/criativos/r1/`, gerados por `gerar_criativos_r1.py`, telas reais)
| Id | Conceito | Públicos |
|---|---|---|
| cr01 | ENEM 2027: questões comentadas e metas diárias | A |
| cr02 | Concursos: banco com explicação por questão | B |
| cr03 | Redação: correção com devolutiva | A e B |
| cr04 | Custo-benefício: 3 dias grátis, depois assinatura mensal | A e B |
Formatos 1080×1350 e 1080×1920 gerados; 1080×1080 e vídeo curto **não** gerados nesta rodada. Textos sem promessa de aprovação/resultado, sem depoimento, sem "gratuito" permanente.
Textos base — título: "Estude para o ENEM 2027 com questões comentadas" / "Questões de concursos com explicação" / "Treine redação e receba correção" / "3 dias grátis para testar, sem cartão". Corpo: "Mais de 15 mil questões com explicação, metas diárias e simulados no celular. Baixe na Google Play."

## 5. Mensuração (auditada)
- Sem SDK Meta/Firebase. Atribuição agregada pelo Play Install Referrer + RPCs anônimas (token por instalação, sem user_id); detalhes e riscos em `MENSURACAO_CAMPANHAS.md` e `docs/release/PRIVACIDADE_MENSURACAO_CAMPANHAS_1_4_0.md`.
- Investimento, impressões e cliques: lançados à mão em `/partners/campaigns`. Instalação, cadastro, ativos e retenção D1/D7/D30: automáticos **somente se o AAB 1.4.0 estiver na Play**.
- **Lacuna:** assinantes pagos não são atribuíveis hoje. Código dos marcos `paywall_view` e `subscribed` e a migration `20270108000400` estão prontos e testados localmente, mas **não aplicados em produção, não publicados e o AAB 1.4.0+15 gerado é anterior a eles** (precisa refazer). Sem isso, custo por assinante só por aproximação agregada (gasto ÷ novos assinantes no período) — nunca como atribuição individual.
- Nunca preencher dado desconhecido com zero; o painel mostra "—".

## 6. Linha de base (agregada, produção, 08/12)
11 usuários, 0 assinantes pagos ativos. Acervo servível 15.670 questões, 100% com explicação, 82 matérias. A amostra do funil virá só da campanha.

## 7. Metas (hipóteses, não promessas)
CTR > 1,5 % · CPC ≤ R$ 0,80 · custo/instalação ≤ R$ 2,50 · custo/cadastro ≤ R$ 5 · ativação > 50 % · CAC pagante ≤ R$ 35 (desejável ≤ R$ 20).

## 8. Viabilidade financeira
Premium R$ 19,90/mês; líquido ≈ R$ 16,90 após a taxa de 15 % da Play em assinaturas (hipótese; conferir no Play Console). Com CAC R$ 35 o retorno exige ~2,1 meses de permanência; com CAC R$ 20, ~1,2. Com R$ 500 e custo/instalação R$ 2,50 esperam-se ~200 instalações; com 50 % de ativação e 3–5 % de conversão em pagantes isso dá ~3–5 assinantes — **o teste valida o funil, não paga a si mesmo**. Retenção e LTV reais só existirão após 30+ dias de coorte; hoje são desconhecidos.

## 9. Jornada dos 3 dias grátis e Play (auditoria)
Trial: 72 h automáticos na verificação do e-mail, sem cartão; depois exige assinatura. Os anúncios antigos dizem "Gratuito no momento" — **incompatível com a produção atual**; os novos usam "3 dias grátis". Pendente com o dono: confirmar o texto e revisar a ficha da Play (Play Console não foi reaberto nesta rodada).

## 10. Concorrentes (curto)
Biblioteca de Anúncios da Meta não foi consultada nesta rodada. Pendente, sem custo.

## 11. Rotina orgânica
Sem posts criados. Sugestão: 3 posts/semana na página (questão do dia com explicação), sem promessa de aprovação.

## 12. Checklist de lançamento (tudo exige ação do dono)
1. ~~Migrations `0300` e `0400`~~ **aplicadas em produção em 08/12/2026** (ensaio com ROLLBACK; validados constraint de eventos, views, cron `campaign-retention`, RPC; aditivas e compatíveis com o app atual).
2. Rebuild do AAB 1.4.0+15 com os marcos e publicar em teste interno/produção; confirmar o referrer no Play Console.
3. Aprovar textos de privacidade/Data Safety (`PRIVACIDADE_MENSURACAO_CAMPANHAS_1_4_0.md`).
4. Subir as artes r1 nos anúncios (ver §13) e trocar os textos antigos.
5. Adicionar forma de pagamento; ativar a campanha; descartar o rascunho antigo.

## 13. Bloqueio técnico
`ads_create_upload_url` está indisponível na conta (ferramenta em liberação gradual); `ads_creative_upload_media` precisa de URL pública. Publicar as artes em `lucksrei.com/ads/aprovaura/` exige deploy do repositório do site (publicação — não feito sem autorização). Alternativa: enviar pela interface do Ads Manager. Por isso a estrutura Fase 1 **não foi recriada via API**; o rascunho existente segue renomeado (`apv01`, R$ 300 CBO) com artes e textos antigos.

## 14. Acompanhamento
Planilha `docs/marketing/acompanhamento_campanha.csv` (colunas vazias = não medido). Leituras ao Supabase: só agregadas e somente leitura, via `admin_campaign_report`.
