# docs/legal — Minutas jurídicas do AprovaAura

> Atualizada em 01/12/2026 para a 1.3.0 comercial (Premium, pagamentos, IA ativa, parceiros, login social, e-mail confirmado, app para todas as idades). Lista das mudanças: `docs/release/v1.3.0/google-play/07_POLITICAS_PRIVACIDADE_E_TERMOS.md`.
> Minuta para revisão jurídica — não constitui parecer. **Os arquivos desta pasta são a minuta da versão 2027-01-15 (1.3.1, NÃO publicada; procedimento em `ATIVACAO_2027-01-15.md`; contém marcadores `[CONDICIONAL-...]` que bloqueiam a publicação).** A versão vigente em produção (2026-12-01) está em `historico/2026-12-01/`.

## Índice

| Documento | pt-BR | en | es |
|---|---|---|---|
| Termos de Uso | TERMOS_DE_USO.pt-BR.md | TERMOS_DE_USO.en.md | TERMOS_DE_USO.es.md |
| Política de Privacidade | POLITICA_DE_PRIVACIDADE.pt-BR.md | POLITICA_DE_PRIVACIDADE.en.md | POLITICA_DE_PRIVACIDADE.es.md |

Fonte de fatos: `docs/release/FATOS_ETAPA09.md`. EN/ES são traduções do pt-BR (mesmos preços e condições); em divergência vale o pt-BR. Política atual em produção: `aprovaura_privacy_policy.md` (2026-09-28), a ser substituída.

## Versionamento

- **Versão**: `2027-01-15` (provisória; usar a data real da ativação). Vigente hoje: `2026-12-01` (snapshot em `historico/2026-12-01/`). Cada documento publicado tem número de versão e data de vigência próprios.
- **Vigência**: a versão 2026-12-01 de Termos e Política entra em vigor com a ativação via `publish_legal_version(..., requires_reaccept => true)` (ver `docs/legal/ATIVACAO_2026-12-01.md`); exige novo aceite de todos os usuários.
- **Idiomas**: pt-BR, en, es — publicar os três da mesma versão, juntos.
- **Publicação**: RPC `publish_legal_version` (migration 20261201000100), que grava a versão em `legal_documents`.
- **Re-aceite**: mudança material (preço, renovação, direitos/deveres, finalidades de dados) exige nova versão e novo aceite do usuário (registro de aceites por versão); mudança editorial não exige. Aviso prévio razoável antes da vigência.
- URLs públicas: Termos https://lucksrei.com/projects/aura/terms/ · Privacidade https://lucksrei.com/projects/aura/privacy/ (não quebrar) · Exclusão https://lucksrei.com/projects/aura/data-deletion/ · Suporte https://lucksrei.com/projects/aura/support/.

## Lacunas [PENDENTE-DONO] consolidadas

Dados do responsável (Termos e Política):
1. Razão social: **preenchido** (Lucas Diogo Franca, marca Lucksrei, como no site oficial)
2. CNPJ: **preenchido** (54.868.173/0001-55, do site oficial)
3. Endereço: **preenchido pelo dono em 01/12/2026** (Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO, Brasil). `tool/legal/build_site_pages.py --check` bloqueia a publicação se algum marcador `[PENDENTE-...]` voltar. A Política vigente em produção até a ativação (2026-09-28) não cobre login com Google/Apple
4. Canal de suporte/privacidade: **preenchido** (marketing@lucksrei.com, já publicado em `…/support/`)
5. Encarregado: minutas indicam o próprio controlador; dispensa a confirmar com advogado (Res. CD/ANPD 2/2022)

Decisões bloqueadoras:
6. Idade: **Decidido (01/12/2026): o app é para TODAS as idades** (crianças, adolescentes e adultos); a classificação etária indicativa das lojas não equivale a maioridade; contratação de planos pagos por maior de 18 anos ou responsável legal (ou com sua autorização); sem CAPTCHA no cadastro. Termos §1 e Política §10 já refletem isso. Substitui a decisão anterior de público 18+
7. Menores: professores parceiros acompanham alunos de qualquer idade mediante autorização registrada e elegibilidade verificada (responsável legal quando aplicável; Termos §13, Política §10); RIPD ainda pendente
8. IA da redação: **atualizado em 01/12/2026**: disponível na 1.3.0 para Premium/teste, 3/dia, sem chatbot; provedores Groq + Cloudflare Workers AI (Gemini integrado e NÃO usado); sem identificadores; minutas (Política §5, Termos §12) descrevem a IA como ativa. Publicar os textos só junto com a ativação da IA no servidor. Ver `docs/qa/IA_CORRECAO_MULTIPROVEDOR.md`
9. Informar na Política a camada/provedor efetivos **somente ao reativar o envio** (hoje: suspenso, nada é enviado)
10. Prazo de guarda fiscal dos dados financeiros (contador)
11. Prazo de guarda do registro de aceites
12. Mecanismo de transferência internacional e regiões de cada provedor
13. RIPD e revisão por advogado de todas as minutas

Incertos (do FATOS, não afirmados nos textos): aplicação do CDC art. 49 a assinatura digital in-app; reembolso via Apple/Google conforme política da loja; prazo exato dos logs do Gemini (camada paga); nível de verificação de idade exigido pela ANPD.

## Fontes legais citadas (todas do FATOS_ETAPA09)

- CDC (Lei 8.078/1990), art. 49 — arrependimento de 7 dias
- Decreto 7.962/2013 — contratação eletrônica (identificação do fornecedor, cancelamento eletrônico, resposta em até 5 dias)
- LGPD (Lei 13.709/2018): art. 7º (bases legais), art. 14 (crianças e adolescentes; melhor interesse), arts. 15–16 (término do tratamento), art. 18 (direitos); Enunciado CD/ANPD 1/2023
- Marco Civil da Internet, art. 15 — registros de acesso por 6 meses
- ECA Digital (Lei 15.211/2025) e Decreto 12.880/2026; ECA art. 2º (definição de criança)
- Código Civil — capacidade (menores de 16 e 16–17; art. 180)
- Termos da API Gemini: https://aistudio.google.com/docs/terms (efetivo 23/03/2026)

Observação: os arts. 18 e 33 da LGPD aparecem nos textos como referência de direitos do titular e de transferência internacional, mas o FATOS não os detalha; o revisor jurídico deve confirmá-los.
