# Smart Link `/baixar` (distribuição)

URL única: `https://aprovaura.lucksrei.com/baixar` (também no `workers.dev`). Código: `worker/index.mjs`; testes: `node --test worker/index.test.mjs`; config: `wrangler.toml` (`main` + `run_worker_first` só para `/baixar*`; o resto do site segue direto dos assets).

| Aparelho | Destino |
|---|---|
| Android | Google Play `com.lucasdiogof.aprovaura` |
| iPhone / iPad | App Store `apps.apple.com/br/app/aprovaura/id6817047910` |
| Windows / Linux / ChromeOS | Web `/` |
| Mac | página mínima: com toque (iPad que se diz Mac) → App Store; senão → Web |
| Navegador interno (Facebook/Instagram/WhatsApp/Messenger/TikTok…) | página com botões das 3 opções + tentativa automática da loja do aparelho |
| Robôs de preview (facebookexternalhit, WhatsApp…) | página com tags OG, sem redirecionar |
| Desconhecido | página com Google Play, App Store e navegador (pt/en/es por Accept-Language) |

## Parâmetros
- Web: repassa a query inteira (`ref`, `utm_*`, `fbclid`…); o app Web já guarda `?ref=` (inalterado).
- Play: repassa como `referrer` só `utm_source/medium/campaign/content/term` válidos (`[a-z0-9_-]{1,40}`, minúsculos) + `ref` (4–12 alfanum.). O app lê só o formato `utm_source=meta…` (`campaign_attribution.dart`); `ref` viaja no referrer mas **o app Android ainda não o lê** (o código do professor só vale na Web hoje).
- App Store: link limpo. Atribuição iOS por campanha exige link de campanha do App Store Connect (`pt`/`ct`), que não usamos.
- `?to=android|ios|web` força o destino (QR por plataforma, testes).
- Respostas com `Cache-Control: no-store` e `noindex`.

## Limites
- Detecção por User-Agent; navegadores internos e iPadOS-como-Mac são heurísticas.
- Meta/Instagram podem abrir a loja dentro do próprio webview; por isso a página de botões.
- Deploy: `npm run`-less — `flutter build web` + `npx wrangler deploy` (ver `scripts/deploy-web.sh`). Um deploy sem `worker/` derruba o `/baixar`.
