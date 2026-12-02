# AprovAura 1.3.2 (+14): notas de atualização e pacote de metadados

Textos de "O que há de novo" (Apple) e "Novidades" (Google Play) da 1.3.2, um arquivo por loja e idioma, prontos para colar. Nada foi enviado às lojas.

| Arquivo | Caracteres | Limite |
|---|---|---|
| `apple_pt-BR.txt` | 290 | 4000 |
| `apple_en-US.txt` | 270 | 4000 |
| `apple_es-MX.txt` | 309 | 4000 |
| `google_pt-BR.txt` | 323 | 500 |
| `google_en-US.txt` | 310 | 500 |
| `google_es-419.txt` | 347 | 500 |

Prompt para o Mac: `PROMPT_MAC_IOS_1_3_2.md`.

## Decisão do dono (Pix e cartão)
As notas da Apple citam só a assinatura pela App Store (menção a pagamento externo em metadados de iOS pode gerar rejeição). As do Google Play citam "Pix e cartão no site". Se preferir, apague esse trecho no Play.

## Contagens finais dos textos de ficha (após troca para "AprovAura", 72 horas e remoção do limite diário)
Fonte: `docs/release/APPLE_PROXIMA_VERSAO_PRONTO.md` (Apple) e `docs/release/v1.3.0/google-play/01_FICHA_DA_LOJA.md` (Play). Contagem em caracteres Unicode; palavras-chave em bytes UTF-8.

| Campo (limite) | pt-BR | en-US | es-MX / es-419 |
|---|---|---|---|
| Apple nome (30) | 9 | 9 | 9 |
| Apple subtítulo (30) | 25 | 24 | 28 |
| Apple texto promocional (170) | 140 | 141 | 160 |
| Apple palavras-chave (100 bytes) | 99 | 92 | 93 |
| Apple descrição (4000) | 2367 | 2351 | 2525 |
| Play título (30) | 28 | 25 | 26 |
| Play descrição curta (80) | 72 | 73 | 78 |
| Play descrição completa (4000) | 2798 | 2779 | 3028 |

Os "Novidades" da 1.3.1 no mesmo arquivo Apple (272, 275 e 286 caracteres) foram atualizados, mas são substituídos pelas notas desta pasta.

## Menções mantidas de propósito
- Avisos "HISTÓRICO" em `docs/store-listings/**` e registros (`PROXIMA_VERSAO_METADADOS.md`, `FATOS_ETAPA09.md`, QA/homologação, `10_STATUS.md`): descrevem estados passados ou o que foi corrigido; reescrevê-los apagaria a trilha de auditoria.
- Gemini: só aparece como "desligado/não usado" (privacidade correta) ou em registros históricos e no backlog técnico (`GEMINI_API_KEY` opcional). Provedores atuais: Groq e Cloudflare Workers AI.
- "3/dia" em docs técnicos de QA/custos (`docs/qa/IA_*`): registram o limite que existia na homologação e o cálculo de custo da época.
- "3 dias" do estorno automático do Google para compras não confirmadas (`03_ASSINATURAS_E_PLANOS.md`): regra do Google, sem relação com o teste.
- "sem cartão" em `MATRIZ_DADOS_PRIVACIDADE.md`/`CHECKLIST_GOOGLE_PLAY_CONSOLE.md` (histórico de compras "sem cartão") e nas análises de famílias: significa que o app não guarda dados de cartão (correto e desejável).
- `docs/legal/**` (políticas e termos publicados) e `docs/release/email_previews/*.html` não foram alterados: mudança de texto legal exige nova versão publicada e aceite, e os e-mails vêm do código. Ainda contêm a grafia "AprovaAura".
- Nomes técnicos (`aprovaura_premium_monthly`, `aprovaura_premium_annual`, bundle id `com.lucasdiogof.aprovaura`) continuam em minúsculas.

## Pendências só do dono (consoles)
1. App Store Connect: renomear o app para "AprovAura" (hoje "Aprovaura"), nomes de exibição das assinaturas ("AprovAura Premium Mensal/Anual") e o grupo de assinatura, se quiser padronizar. Colar texto promocional, descrição e notas da 1.3.2.
2. Google Play Console: título "AprovAura: ENEM e Vestibular" (hoje "Aprovaura"), descrições, "Novidades" e nomes dos produtos de assinatura.
3. Atualizar os textos publicados que ainda dizem "até 3 por dia", "3 dias" ou "sem cartão" (a ficha publicada pode ainda tê-los).
4. Notas de revisão da Apple (inglês, §3 de `APPLE_PROXIMA_VERSAO_PRONTO.md`): já sem limite diário; trocar a senha da conta demo conforme combinado.
5. Enviar o IPA pelo Transporter e escolher o build 14.
