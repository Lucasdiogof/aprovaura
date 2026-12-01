# Apple: conferência pós-aprovação e metadados para a próxima versão (01/12/2026)

Leitura no App Store Connect (app 6817047910; iOS 1.3.0 "Pronto para distribuição"). Nada foi alterado: todos os campos da versão 1.3.0 estão bloqueados (somente leitura; "Salvar" desabilitado) e não foi criada nova versão.

## Conferido (OK)
- Assinaturas (grupo AprovaAura Premium, ambas Aprovadas): mensal `aprovaura_premium_monthly` R$ 19,90; anual R$ 189,90 (Brasil). Nome/descrição pt-BR, en-US, es-ES corretos, sem "free trial".
- Textos en-US/es-MX/pt-BR: preços citados R$ 19,90/R$ 189,90 (não há "190,00" em nenhum idioma).
- App Privacy publicada há ~2 h: ID de usuário, suporte ao cliente, nome, e-mail, histórico de compras, outros conteúdos do usuário, interações com o produto (todos vinculados, uso: funcionalidade). Diferença para INFORMACOES_PRIVACIDADE.md: lista tem "Suporte ao cliente"; "Other Diagnostic Data" não aparece (conferir se é intencional). URL de privacidade: https://lucksrei.com/projects/aura/privacy/. URL "opções de privacidade do usuário": vazia (sugerido https://lucksrei.com/projects/aura/data-deletion/; mudança de URL de política exige nova versão).
- Classificação etária: 13+ global (172 regiões), 16+ Vietnã, 12 Brasil (A12), 12+ Coreia. Não é 18+. Atenção: o 13+ global sugere resposta anterior (ex.: conteúdo de usuário ou web); refazer o questionário novo na próxima versão (ver abaixo).
- Disponibilidade: versão 1.3.0 "Pronto para distribuição" (na loja).

## A corrigir na PRÓXIMA versão (campos bloqueados agora)
1. Texto promocional pt-BR: "...Comece com 3 dias de teste, sem cartão..." -> remover "sem cartão". Mesmo em en-US ("no card needed") e es-MX ("sin tarjeta").
2. Descrição pt-BR: "Teste de 3 dias sem cartão..." (en: "with no card"; es: "sin tarjeta") -> remover a expressão.
3. Questionário de classificação etária: responder as novas perguntas (compartilhamento de localização e namoro/relacionamentos: Não) até 12/01/2027 (fonte oficial Apple, aviso de 02/11/2026; descritores Shared Location e Dating and Relationships); reavaliar para que o resultado reflita só o conteúdo real.
4. Declarações China continental (Avaliação de Segurança e conteúdo gerado por IA): só se for distribuir na China; senão ignorar (prazo 31/01/2027).
5. URL das opções de privacidade; capturas antigas e notas de revisão conforme APPLE_POS_APROVACAO.md.
Observação: "Novidades" e notas de revisão estão coerentes com 72 h/IA 3 por dia; a nota cita sandbox (remover quando o sandbox for desligado).

## Sandbox / mecanismos temporários de revisão (nada desativado)
- Conta demo da revisão (App Store Connect, em Informações de revisão): existe, senha NÃO reproduzida aqui. Trocar a senha e remover cortesia Premium só pelo dono, depois de decidir se haverá nova revisão (a próxima versão exigirá de novo a conta).
- Produção (somente leitura): `payment_providers_config` apple produção ON, apple sandbox ON, google produção ON, google sandbox OFF, mercadopago produção ON, sandbox OFF. `payment_test_users`: 4 linhas (25/11 a 01/12), identidades não listadas.
- `BILLING_TEST_ENTRY`: define de build (`env_config.dart`, `tool/release/ios_build.sh`), só em builds de teste; builds de loja não o usam.
Proposta: manter `apple/sandbox` ligado (só vale para quem está em `payment_test_users`, não afeta usuários reais) enquanto houver TestFlight/nova revisão; após a Apple ficar estável, desligar apple/sandbox e remover usuários de teste, preservando o registro de homologação. Não removo nada sem confirmação do dono, pois não distingui por leitura qual dos 4 usuários é só da revisão.
