# Prompt — testar o AprovAura no iOS (rodar no Claude Code no Mac)

Cole o texto abaixo numa sessão do Claude Code aberta na pasta do projeto `aura`, num Mac com Xcode.

---

Você vai validar o AprovAura (Flutter) no iOS. Responda sempre em português, com relatório conciso no fim.

## Regras
- Não gere IPA/arquivo de release, não publique em loja, não faça push nem commit.
- Não altere versão/build nem arquivos fora do que o teste exigir. Se achar bug, descreva (arquivo, causa provável, passos); só corrija se eu pedir.
- Credenciais: nunca imprima segredos. O `env.json` já existe na raiz; use-o sem exibir o conteúdo. Eu faço o login manualmente quando o app pedir; não digite senhas.
- Use simulador iOS para tudo, e aparelho físico só onde indicado. Salve prints em `~/aprovaura_ios_qa/` e liste os caminhos completos no relatório.

## Preparação
1. `flutter --version`, `flutter doctor -v` (anote problemas de iOS/Xcode/CocoaPods).
2. `flutter pub get`, `cd ios && pod install && cd ..`.
3. `flutter devices`; escolha um iPhone simulador recente (e, se houver, um iPhone SE/tela pequena para checar layout).
4. `flutter run -d <id> --dart-define-from-file=env.json`. Registre erros de build/runtime (`flutter logs`).
5. Peça que eu faça login quando a tela de login aparecer.

## Teste 1 — Leitura em voz alta das questões (VoiceOver/TTS)
Em Praticar (e em uma prática de Trilha):
- Toque no botão de alto-falante ("Listen to the question"): a voz fala enunciado e alternativas? Confira no idioma do app em PT, EN e ES (troque em Configurações); veja se a voz do idioma existe no iOS (Ajustes > Acessibilidade > Conteúdo Falado) e se o app trata a ausência sem travar.
- Responda a questão: depois de responder, a leitura inclui gabarito e explicação?
- Pare no meio (botão de novo / trocar de questão / voltar): o áudio para? Não sobrepõe vozes?
- Siga com o telefone em modo silencioso: comportamento esperado do TTS (anote).
- Fórmulas e símbolos (R$, %, frações): são lidos de forma compreensível?
- Ligue o VoiceOver (aparelho físico; no simulador use o Accessibility Inspector): o botão tem rótulo, os alvos têm >= 44pt, e o foco segue a ordem enunciado > alternativas > explicação?

## Teste 2 — Login com Apple (aparelho físico, não simulador)
- Só execute se a configuração externa (Apple Developer: Sign in with Apple no App ID e capability no Xcode; Supabase: provedor Apple habilitado) estiver feita. Verifique no Xcode (Runner > Signing & Capabilities) se a capability "Sign in with Apple" existe. Se não, reporte e pule.
- Fluxo: Sair da conta > "Continuar com Apple" > autorizar com ocultar e-mail e também com e-mail real. Confirme: entra no app, o perfil/conta é criado uma vez, sair e entrar de novo reaproveita a mesma conta, cancelar o diálogo da Apple volta à tela de login sem erro feio.
- Excluir conta (se a opção existir no app): confirme que o fluxo de revogação funciona (exigência da App Store).

## Teste 3 — Trilhas
Abra Trilhas > "Educação financeira pessoal" (categoria ativa ENEM; se aparecer "Ainda não há questões", troque a categoria em Praticar).
- Home: card "Continue estudando" mostra o título da etapa sem o sufixo ": teoria e prática".
- Abra a etapa 3: leia as 2 fichas (botão "Marcar como estudada" no fim de cada ficha), volte e confirme que a ficha da etapa atualiza sozinha ("Teoria estudada"), sem mensagem de erro antiga.
- Pratique até a meta: o contador mostra no máximo a meta (ex.: 8/8, nunca 10/8) e aparece "Etapa concluída" com botão da próxima etapa.
- Etapa de revisão e avaliação final: abrem e mostram contagem; anote o resultado final (hoje é a tela genérica, sem aprovado/reprovado, o que é conhecido).
- Gestos: o "voltar" por deslize na borda esquerda funciona em todas essas telas e as folhas (bottom sheets) fecham ao arrastar.

## Teste 4 — Geral iOS
- Tema claro e escuro (Ajustes do iOS): Trilhas, Praticar e Home legíveis, sem texto cortado.
- Texto grande (Ajustes > Acessibilidade > Tamanho do texto, nível máximo): sem overflow nas telas acima.
- Notch/Dynamic Island e barra inferior: nada coberto (safe area), teclado não cobre campos.
- Rotação: app deve se comportar como esperado (anote se estiver travado em retrato).
- Abrir links externos (referências das fichas) abre no Safari/in-app sem travar.
- Console: liste warnings/erros recorrentes do `flutter logs`.

## Relatório final
Tabela por teste: Passou / Falhou / Não testado (com motivo), prints, passos para reproduzir cada falha, e o que ficou bloqueado por configuração externa. Termine com 1–2 linhas sobre riscos e o que não foi verificado.
