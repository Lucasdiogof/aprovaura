# Pendências do Aurudo 2.0 (depois da fase 10)

## Para a aprovação (próximo passo)

1. **Android físico.** Instalar `Aurudo_Lab_Fase10_ARM64.apk` e seguir `INSTRUCOES_ANDROID.md`: fluidez, 100%, "mandou bem", normal, acolhimento, conquistas, transparência, tempo de reação, tema claro e escuro, segundo plano, movimento reduzido, rollback.
2. **iOS.** Rodar `PROMPT_AURUDO_VALIDACAO_IOS.md` numa sessão no Mac. Nada foi testado em iOS.
3. **Enviar a branch ao remoto**, se a validação iOS for feita em outra máquina. Isso depende da sua autorização: nada foi enviado.

## Depois de aprovado (integração definitiva)

4. **Ativação** (doc 14, §6): define de release + `enabled` começando ligado, num commit próprio; o Aurudo atual fica como `legacy` por pelo menos uma versão.
5. **Merge na main**, depois da revisão. A branch está sobre a main `4112c3bf`; conferir se a main andou.
6. **Release com R8** e medida do tamanho final. O `media3` aparece com cerca de 2,5 MB de dex no build profile.
7. Decidir se o app leva só 360 px (−1,32 MB) ou mantém 360 + 480. O player escolhe 480 quando o palco passa de 420 px físicos: o palco de 160 dp já passa disso em celulares de densidade a partir de ~2,7x. Só 360 deixaria o Aurudo um pouco menos nítido nesses aparelhos. Avaliar no celular físico.

## Guardado para o futuro (não reativar sem pedido)

- **Farm de aura:** só volta com um clipe refeito (o olho fechado foi reprovado). Os clipes estão em `aurudo2_lab/` e os masters fora do git.
- Entradas e aceno (`entrance_*`, `greet`, `idle_e2`): sem uso nas telas desde que o 2.0 saiu do onboarding.
- **Web animada:** player HTML com alfa empilhado. Por enquanto fica a imagem estática ou o Aurudo atual.

## Conhecidos e aceitos

- O APK do lab é profile, assinado com chave de debug: serve para avaliação, não para loja.
- As pastas `armeabi-v7a` e `x86_64` do APK têm só 2 bibliotecas pequenas de plugins. Aparelhos só de 32 bits não abrem o lab.
- Os números de desempenho até aqui são de emulador x86 com decodificação por software. Não valem como celular real.
- Um achado do analisador num teste de fase anterior (`aurudo_player_audit_test.dart:117`, `prefer_const`) ficou como estava, fora do escopo.
