# Aurudo 2.0: motion e animações

Laboratório interno, fora de produção, na branch `feat/aurudo-2-motion`. Nada aqui altera telas, backend ou lojas.

## Documentos

1. [01-PESQUISA_REFERENCIAS.md](01-PESQUISA_REFERENCIAS.md): engenharia reversa do Enxovaly e pesquisa do Duolingo.
2. [02-AUDITORIA_AURUDO_ATUAL.md](02-AUDITORIA_AURUDO_ATUAL.md): inventário do Aurudo e motivos do aspecto travado.
3. [03-ALTERNATIVAS_E_ARQUITETURA.md](03-ALTERNATIVAS_E_ARQUITETURA.md): propostas A, B e C, arquitetura do player e recomendação.
4. [04-RESULTADOS_E_BENCHMARKS.md](04-RESULTADOS_E_BENCHMARKS.md): medições, limitações e próximos passos.

Vídeos em [videos/](videos/) (não versionados; regenerar com os scripts abaixo):

| Vídeo | O que mostra |
|---|---|
| `clip-*-60fps.mp4` | Cada clipe isolado, a 60 fps |
| `sequencia-sem-cortes-60fps.mp4` | Todos os clipes encadeados com o fade do player |
| `comparacao-A-x-C-*-emulador.mp4` | Motor atual (A) e proposta pré-renderizada (C) lado a lado, no emulador |
| `entrada-e-interacao-web.mp4` | Entradas do mascote, acerto, erro e farm após 3 acertos |

## Rodar o laboratório

Android (aparelho ou emulador), em modo profile para medir:

```powershell
flutter run --profile -t lib/main_aurudo_lab.dart
```

Web:

```powershell
flutter run -d chrome --profile -t lib/main_aurudo_lab.dart
```

Atenção: em Android, o lab é instalado com o mesmo pacote do app e substitui o AprovAura instalado no aparelho.

## Regenerar os clipes

Pré-requisitos: Python com Pillow e numpy, ffmpeg, Node e o motor V3 em `docs/marketing/aurudo-engine/`.

1. Copie o motor (`docs/marketing/aurudo-engine/tools/sync.py`) para `tool/aurudo2/clips/assets/aurudo-engine/`.
2. Gere os HTMLs com `python tool/aurudo2/clips/gen.py`.
3. Renderize cada clipe em PNG com alfa, a 60 fps, para `tool/aurudo2/_frames/<clipe>/`:
   `npx.cmd hyperframes render --format png-sequence --fps 60`.
4. Monte os WebP e as prévias com `python tool/aurudo2/pack.py` (`--no-preview` pula os MP4).
5. Gere a sequência de demonstração com `python tool/aurudo2/sequence.py`.

O `pack.py` lê o idle de `_frames/idle_base/` e a inclinação de `_frames/idle_tilt_r/`; os nomes das pastas estão nas constantes do script.

Os WebP de `lib/assets/mascot/aurudo2/` (cerca de 41 MB) também não são versionados. Sem eles, o lab abre normalmente, mas a coluna C mostra "clipe indisponível" até rodar o `pack.py`.

`tool/aurudo2/_frames/` são renders intermediários e não devem ser commitados.
