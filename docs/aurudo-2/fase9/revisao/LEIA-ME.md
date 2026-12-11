# Aurudo 2.0 · Fase 9: pacote de revisão

O relatório completo é o `13-FASE9_INTEGRACAO_EXPERIMENTAL.md`: decisões, números, limitações e pendências.

## Ordem de avaliação

1. **`gravacoes/questoes.mp4`**: sessão real de 7 questões sem mascote durante o bloco. No fim, o resultado com o Aurudo 2.0 e o rollback ao vivo (interruptor "2.0" → Aurudo atual → 2.0).
2. **`gravacoes/conquistas.mp4`**: palco real das conquistas (nível, ofensiva, meta do dia, "mandou bem", acolhimento). Os efeitos ficam atrás do personagem; o halo sai no pico do gesto.
3. **`gravacoes/resultado100.mp4`**: o 100% comemora, porque o farm está fora (olho fechado). A saída no meio da animação descarta na hora.
4. **`transicoes/`**: comparação lado a lado de três versões, em tempo real e 4x mais lento:
   - o fade de 120 ms da fase 8, com fantasma;
   - a política da fase 9;
   - o corte seco.
5. **`medicao/medicao_bench.jsonl`**: primeiro quadro frio × pré-carregado (cerca de 137 ms → 10 ms no p50), decoders, cancelamentos, fps da interface. `medicao_trace.log` é o log bruto. Os números são de emulador x86 com decodificação por software e não valem como aparelho real.
6. **`codigo/`**:
   - os arquivos novos (flag, cenas, lab, testes, ferramentas, manifest);
   - `fase9_diff_rastreados.patch` com as mudanças nos arquivos que já existiam (player, catálogo, personagem, palco de reações, pubspec);
   - as gravações `*.json` com memória/CPU por cena.
7. **`INSTRUCOES_ANDROID_IOS.md`**: como rodar o lab isolado no Android e o roteiro de validação no iOS (não validado).

## Commit

O hash está na mensagem de entrega. Branch `feat/aurudo-2-fase5`, sem push nem merge.

## Fora do ZIP

- O APK do lab: `C:\Users\lucas\AndroidStudioProjects\aura-fase5\build\app\outputs\flutter-apk\app-profile.apk`.
- Os clipes MP4, já versionados no repositório.
- Pesos de IA, venvs e quadros soltos.
