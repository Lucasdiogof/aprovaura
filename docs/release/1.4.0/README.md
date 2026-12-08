# AprovAura 1.4.0+15 — preparação (08/12/2026)

AAB assinado: `C:\Users\lucas\aura-release\1.4.0+15\app-release.aab` (build com `env.json`, `--obfuscate`, `--split-debug-info`; `mapping.txt` e símbolos na mesma pasta). Nada foi enviado à Play.

## Mudanças acumuladas desde a 1.3.2 (versionCode 14)
- Questões reais de 4 ou 5 alternativas de ponta a ponta (migration `20270107000100`, já em produção; cabeçalho `x-aura-options-max: 5`).
- Segurança: `questions` e traduções ocultas protegidas por RLS, privilégio mínimo em funções, `search_path` fixo, `servable_questions` com `security_invoker`.
- Mensuração agregada de campanhas (Play Install Referrer → Supabase), sem SDK de anúncios, sem ID de publicidade, sem envio à Meta; página Campanhas no portal do administrador (ausência de dado aparece como "—", não como zero).
- Web: grafia AprovAura no título e no manifest; testes de acessibilidade do paywall.

## Notas de versão (Google Play, pt-BR, 237/500)
```text
Novidades da 1.4.0:
• Suporte a questões com 4 ou 5 alternativas.
• Melhorias de segurança e de desempenho.
• Correções gerais.
```

## Validações (08/12/2026)
- `flutter analyze`: 0 erros/avisos (só `info` de estilo preexistentes). `flutter test`: todos passam. Testes SQL locais: suíte completa PASSOU.
- Produção (Supabase `cesuqfgrtcitatxvokez`): migrations `20270108000100/200` aplicadas após ensaio com ROLLBACK; `apv01` registrada; RPCs de atribuição: anon e authenticated executam só as 3 de mensuração; as 2 de painel exigem administrador; tabelas e views fechadas; idempotência, deduplicação, formato inválido, campanha não registrada, teto diário e evento sem instalação testados via REST; registros de teste removidos (`campaign_installs/events/metrics` = 0).
- Retenção 180 dias: a limpeza oportunista funciona (testado), mas só roda com tráfego. Para garantia diária há `20270108000300_campaign_retention_cron.sql` (**não aplicada**, pede autorização).

## Gate de versões antigas
- `commercial_config.min_version_android/ios/web` = vazio: nenhum app é barrado por versão. `legacy_client_policy='block'` e `legacy_grace_until` já expirou (04/12): quem não tem acesso (teste de 72 h vencido sem assinatura) recebe `PT402`, com ou sem a 1.4.0; a 1.4.0 não muda essa regra.
- A migration `20270108000200` só libera as 3 RPCs anônimas de mensuração no gate; o corpo restante de `app_pre_request` é idêntico ao de produção (comparado antes de aplicar).

## ATENÇÃO — gratuidade
Produção está com o modelo comercial LIGADO desde 01/12 (`enforcement_enabled=true`, teste de 72 h, Premium R$ 19,90/mês, Google Play e Mercado Pago em produção), e as notas da 1.3.2 já dizem "72 horas grátis". Os anúncios cr01–cr04 dizem "Gratuito no momento", o que **não corresponde** ao app. Decisão do dono antes de ativar a campanha: trocar o texto (ex.: "Comece grátis por 72 horas") ou desligar a cobrança. Nada foi alterado.

## Faixa de teste interno (Play Console) — passos do dono
1. Play Console → Testes → Teste interno → Criar versão → enviar o AAB acima; notas acima; adicionar testadores (lista de e-mails).
2. Instalar pelo link do teste interno. **O referrer de campanha só chega se a instalação vier de um link com `&referrer=utm_source%3Dmeta%26utm_medium%3Dpaid%26utm_campaign%3Dapv01%26utm_content%3Das01%26utm_term%3Dcr01`** (abrir esse link da Play no aparelho do testador, conta inscrita no teste).
3. Conferir no portal (Campanhas) ou por SQL: instalação em `campaign_installs` (campanha `apv01`, criativo `cr01`), depois eventos. Remover os registros de teste ao fim (`delete from campaign_installs where token = ...`).
