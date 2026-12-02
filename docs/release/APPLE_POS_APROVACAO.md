# Apple: metadados a corrigir APÓS a aprovação (1.3.0 build 12)

> 01/12/2026. A revisão da Apple está EM ANDAMENTO: **nada foi alterado no App Store Connect** e nada deve ser alterado até sair o resultado (editar metadados da versão em revisão pode reiniciar ou comprometer a análise). O sandbox Apple segue isolado (conta demo em `payment_test_users`, ligado só até a revisão). Esta lista é para executar depois, na versão aprovada ou na 1.3.1.
> Decisão definitiva do dono: app para TODAS as idades; sem 18+; sem CAPTCHA; classificação etária indicativa não exige maioridade.

## 1. Metadados antigos a corrigir
| # | Onde no App Store Connect | Corrigir | Fonte da resposta correta |
|---|---|---|---|
| 1 | Classificação etária (questionário novo) | Responder sem conteúdo adulto; sem acesso irrestrito à web; sem conteúdo gerado por usuário compartilhado; compras no app = sim. Resultado indicativo (não 18+). Não marcar Kids Category. Remover qualquer sobrescrita para 16+/18+ feita por prudência | `CHECKLIST_APP_STORE_CONNECT.md` §3 |
| 2 | Notas de revisão | Remover "app não é 18+"/"público 13+"; dizer "todas as idades, sem anúncios, sem rede social, sem CAPTCHA"; manter instruções de conta demo e sandbox | `INSTRUCOES_REVISORES.md` |
| 3 | Descrição, texto promocional, palavras-chave (pt-BR, en-US, es) | Conferir "mais de 80 matérias" e "mais de 10 mil questões" (82 matérias; 10.660 questões, 10.630 servidas); sem menção a 18+/adultos; redação por IA descrita como Premium, 3/dia | `TEXTOS_DAS_LOJAS.md`, `docs/store-listings/apple/*.md` |
| 4 | App Privacy | Conferir: e-mail, nome, ID, **Purchase History**, Other User Content (redações; a correção por IA envia o texto a Groq/Cloudflare quando usada: vinculado ao usuário, sem rastreamento), Other Diagnostic Data. Rastreamento: Não | `CHECKLIST_APP_STORE_CONNECT.md` §4 e §5 |
| 5 | Assinaturas (grupo AprovAura Premium) | Mensal R$ 19,90 e anual R$ 189,90 (a Apple não tem ponto de R$ 190,00). Nomes/descrições PT/EN/ES sem "free trial" (o teste de 72 h é do app) | `INFO_ASSINATURAS.md` |
| 6 | Capturas e prévia | Remover capturas antigas (08/10) com identidade antiga e correção por IA sem contexto; usar nova identidade e paywall | `ROTEIRO_SCREENSHOTS.md` |
| 7 | URL de Política e de opções de privacidade | https://lucksrei.com/projects/aura/privacy/ e /data-deletion/; só depois de publicada a Política nova (todas as idades, com o endereço abaixo) | agente de docs/legal |
| 8 | Endereço do desenvolvedor (Termos/EULA/ficha) | Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO, Brasil | decisão do dono |
| 9 | "O que há de novo" | Usar `NOTAS_DA_VERSAO.md` (Premium com teste de 72 h, IA sem limite diário, login Google/Apple); sem "Premium desligado" | `NOTAS_DA_VERSAO.md` |
| 10 | Conta demo da revisão | Depois da aprovação trocar a senha e remover a cortesia Premium se não for mais necessária | dono |

## 2. Depois da aprovação, no servidor (não nesta etapa)
Ligar o provedor Apple de produção e desligar `apple/sandbox` somente na ativação coordenada (`FLAGS_E_COMPATIBILIDADE.md`). Teste de compra sandbox com o Apple ID de teste antes de liberar.

## 3. Não tocar agora
Versão em revisão, grupo de assinatura, preços, App Privacy, classificação etária, capturas, notas de revisão e builds.
