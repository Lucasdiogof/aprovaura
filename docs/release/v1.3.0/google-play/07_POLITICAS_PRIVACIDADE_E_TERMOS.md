# 07 — Políticas de Privacidade e Termos: o que mudou e o que ainda falta

> Os arquivos `docs/legal/*` (PT/EN/ES) JÁ FORAM atualizados nesta entrega e as páginas do site foram regeneradas com `python tool/legal/build_site_pages.py` (resultado: sobram 3 marcadores por documento, todos Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO, Brasil; o `--check` bloqueia a publicação enquanto existirem). **Nada foi publicado** (site, `publish_legal_version`). Minuta, não parecer jurídico. Versão do texto: 2026-12-01.

## 1. Política de Privacidade (3 idiomas): alterações feitas
| Seção | Mudança |
|---|---|
| §2 (tabela, linha Professor) | Inclui dados do professor parceiro (nome de divulgação, código, percentual, chave Pix) tratados no portal de professores |
| §4 (operadores) | Linha de IA passa a "Provedores de IA (Groq e Cloudflare Workers AI; Gemini não é usado)", sem "gratuitos / só se habilitado" |
| §5 (IA) | Reescrita: correção por IA **disponível** para Premium/teste; 3/dia; sem chatbot; sem identificadores; histórico guardado na conta; provedores e retenção documentados; resposta é gerada por IA, pode errar; canal para reportar resposta inadequada (e-mail) |
| §10 (antes "Crianças e adolescentes") | [CORRIGIDO 01/12: o texto "maiores de 18" foi SUPERADO pela decisão do dono; o agente jurídico reescreve para todas as idades] Serviço para todas as idades, sem exigência de maioridade; canal para responsáveis; sem perfilamento; compartilhamento de desempenho indisponível. O título da seção mantém-se por compatibilidade de âncoras [CONFIRMAR renomear para "Idade mínima"] |
Já cobertos pela minuta anterior (mantidos): login Google/Apple e token Apple (§2.1), confirmação de e-mail e Resend (§2.1/§4), pagamentos Play/Apple/Mercado Pago (§4), teste único por hash (§2.1), exclusão de conta com revogação Apple (§8), indicação de professor (§9), retenção (§7).

## 2. Termos de Uso (3 idiomas): alterações feitas
| Seção | Mudança |
|---|---|
| §1 | [SUPERADO 01/12] Esta linha dizia 18+; a decisão definitiva do dono é todas as idades (a reescrita fica com o agente de docs/legal) |
| §2 | "com correção por IA" (sem "quando disponível") |
| §5 | Remove "cobrança ainda não está ativa"; Premium ativo, preços de referência, preço exibido pela loja, mudança com aviso |
| §12 | IA disponível, 3/dia, só para Premium/teste, estimativa de estudo, sem identificadores, não enviar dados pessoais/ilegais, canal de reporte, cota só consumida em correções concluídas |
Mantidos: §4 teste de 72 h, §6 meios por plataforma (Play Billing/StoreKit/Mercado Pago só web), §7 cancelamento, §8 reembolso/CDC art. 49, §11 cortesias, §13 professor/desempenho.

## 3. O que ainda depende de decisão ou de ação
1. **Endereço do controlador**: RESOLVIDO (01/12): Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO, Brasil. Falta apenas gerar/publicar os documentos com o endereço (agente de docs/legal).
2. **Publicação coordenada** (não feita): `publish_legal_version` para Termos e Política nos 3 idiomas, na ativação (09). Hoje o site tem a política `2026-09-28` e **Termos em 404**; a Política do site NÃO cita login Google/Apple nem Premium. A Play Store exige a URL da política coerente com o Data safety: **publicar antes do envio para produção**, ou aceitar o risco de divergência temporária [CONFIRMAR com coordenador].
3. **Re-aceite**: mudança material (Premium, IA, todas as idades) exige nova versão e novo aceite (README legal, "Versionamento").
4. **Texto do aceite no app**: NÃO declarar 18+; aceite sem exigência de maioridade (UI de aceite fica com o agente de privacy/aceite).
5. **Retenções a validar**: prazo fiscal (contador), `trial_grants` sobrevive à exclusão (decisão do dono), prazo do registro de aceites, logs de Resend/Cloudflare/Supabase.
6. **Compartilhamento de desempenho com professor** segue "indisponível": se for ligado antes da publicação, reescrever §9 da Política e §13 dos Termos e rever o Data safety.
7. **Mecanismo de reporte de IA** (política Play de IA): hoje só e-mail; se o Play exigir fluxo no app, é item de produto [CONFIRMAR].
8. **Revisão por advogado** de todas as minutas e RIPD (pendentes desde a Etapa 09).
9. Termos §5 cita preço da App Store (R$ 189,90): mantido por existir iOS; se o lançamento for só Google, o coordenador pode removê-lo [CONFIRMAR].
10. Texto antigo "Substitui a política de 28/09/2026" no início da Política: manter até a publicação.
