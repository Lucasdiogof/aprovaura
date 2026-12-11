# Aurudo Lab no celular Android: instalação e roteiro de avaliação

## Instalar

1. Copie `Aurudo_Lab_Fase10_ARM64.apk` para o celular, ou use `adb install` com o celular conectado por USB e com a depuração USB ligada.
2. Abra o arquivo e permita "instalar apps desconhecidos" para o app usado na abertura (Arquivos ou Drive).
3. O app aparece como **Aurudo Lab**, ao lado do AprovAura oficial. Ele não substitui o oficial nem usa a sua conta.
4. Requisito: celular ARM64, ou seja, praticamente todo Android de 2017 em diante. Aparelhos só de 32 bits não abrem.

Para desinstalar: segure o ícone e escolha Desinstalar, ou rode `adb uninstall com.lucasdiogof.aprovaura.aurudolab`.

## O que tem no lab

- **Questões**: sessão real com 7 questões de exemplo. O mascote não aparece durante o bloco, só no resultado.
- **Conquistas**: o palco real; os chips trocam entre nível, ofensiva, meta do dia, ótimo, normal e acolhimento.
- **Resultado 100%**: o palco do 100% (comemoração).
- **Medição**: compara o primeiro quadro frio com o pré-carregado. Não é necessária na avaliação, e cada modo leva cerca de 80 s.
- Interruptor **2.0 / atual** no topo direito: alterna na hora entre o Aurudo 2.0 e o Aurudo de hoje (rollback).

## Roteiro de avaliação (cerca de 10 min)

| # | O que fazer | O que observar |
|---|---|---|
| 1 | Questões: acerte todas as 7 → Ver resultado | **100%**: comemoração (salto) com o halo de aura no pico; os textos e o botão aparecem sem esperar a animação |
| 2 | Questões: acerte 4 a 6 de 7 | **"Mandou bem"** (50–99%): também comemora |
| 3a | Questões: acerte 1 a 3 de 7 | **Resultado normal** (menos de 50%): braços para cima (correct) |
| 3b | Questões: erre todas | **Acolhimento** (comfort), sem nada que pareça bronca |
| 4 | Conquistas: toque em cada chip | Os efeitos (nível, chama, anel) ficam **atrás** do personagem; nunca há dois Aurudos sobrepostos |
| 5 | Em qualquer palco | **Fluidez** do gesto; **transparência** (sem caixa nem borda escura em volta); **tempo de reação** entre o toque e o gesto |
| 6 | Ative o tema escuro do sistema e repita o 1 ou o 4 | Transparência no fundo escuro; nenhum halo preto |
| 7 | No meio de uma animação, vá para a tela inicial do celular e volte | **Retorno do segundo plano**: o repouso volta a respirar, sem quadro preto nem travamento |
| 8 | No meio de uma animação, toque em voltar | A tela sai na hora |
| 9 | Interruptor "2.0" → "atual" no resultado | **Rollback**: o Aurudo de hoje volta na hora; ao religar, o 2.0 volta |
| 10 | Acessibilidade → remover animações, depois abra um resultado | Sem gesto: o Aurudo fica parado no repouso, e o resto da tela funciona normal |

Anote para cada item: ok / estranho / ruim. Se der, grave a tela pelo próprio celular nos itens que ficarem estranhos.

## Se algo falhar

- Se o vídeo não abrir, o lab mostra a imagem estática do Aurudo: o app não trava. Isso também é um resultado útil; anote o modelo do celular.
- Logs (opcional, com o celular conectado): `adb logcat -s flutter | findstr AURUDO`.
