# Identificação verificada do APK do laboratório (fase 10)

Arquivo: `C:\Users\lucas\OneDrive\Desktop\Aurudo_Lab_Fase10_ARM64.apk`. Ele foi copiado na hora, depois do build; esse caminho não é reutilizado para nenhum outro build.

Tudo abaixo foi lido **do arquivo final**, não deduzido do comando de build. Ferramentas: `apkanalyzer` (cmdline-tools) e `aapt2 dump badging`.

| Item | Valor verificado | Como |
|---|---|---|
| Package ID | `com.lucasdiogof.aprovaura.aurudolab` | `apkanalyzer manifest application-id` e `aapt2 dump badging` |
| Nome do app | `Aurudo Lab` | `aapt2`, `application-label` |
| Versão | `1.5.1-aurudolab-f10` (versionCode 18) | `apkanalyzer manifest version-name/version-code` |
| Arquitetura | `arm64-v8a`. `libflutter.so` e `libapp.so` existem **só** em arm64. As pastas `armeabi-v7a` e `x86_64` têm só 2 bibliotecas pequenas de plugins (`libdartjni`, `libdatastore_shared_counter`). | listagem de `lib/` no zip |
| Tamanho | 44.336.204 B (42,3 MB); as entradas somam 44.096.384 B, sem bytes órfãos | arquivo |
| SHA-256 | `3b20147af7c2a29831726e5b09a83b31a0276a9761072741aee79d8b04fa1290` | arquivo |
| Origem | `git archive 2778c7f2` numa pasta nova (checkout limpo), `flutter pub get`, build abaixo | — |
| Modo | profile: AOT como o release, assinado com a chave de debug, `debuggable=true` | `apkanalyzer manifest debuggable` |
| Flag `AURUDO2_LAB` | **true** | No `libapp.so` está o texto do ramo "com a flag" ("Dados de exemplo; nada é gravado fora do aparelho."). O texto do ramo "sem a flag" ("Build sem AURUDO2_LAB: só o Aurudo atual.") foi eliminado pelo compilador, porque `Aurudo2Flag.available` é constante. |
| Assets do Aurudo 2.0 | só produção: idle, correct, comfort, celebrate em 360/480 + still + manifest (10 arquivos, 2.225.650 B); nenhum `aurudo2_lab` | listagem de `flutter_assets/` no zip |
| Dados reais | **nenhum acesso** | Veja abaixo. |

Por que não há acesso a dados reais:
- o lab (`lib/main_aurudo_fase9.dart`) não chama `Supabase.initialize`;
- registra só repositórios falsos (auth sem usuário, progresso, favoritos, denúncia, 7 questões de exemplo);
- o build não recebeu `SUPABASE_URL`, e o texto "supabase.co" não aparece no `libapp.so`.

A permissão INTERNET e as outras herdadas do manifesto do app continuam declaradas, mas nada no lab as usa.

Instala **ao lado** do AprovAura oficial: outro applicationId, outro nome e outro esquema OAuth (`com.lucasdiogof.aprovaura.aurudolab`), então o login do app oficial não é capturado.

## Correção do processo de entrega

- **Fase 9 (APK errado).** O `app-profile.apk` informado foi sobrescrito por um build do app principal, feito para medir o tamanho. Por isso o arquivo tinha `com.lucasdiogof.aprovaura`, a versão 1.5.1 e 3 arquiteturas. O erro foi entregar um caminho compartilhado de `build/` sem conferir o manifesto.
- **Fase 10, primeira tentativa.** Na primeira compilação, a verificação achou no bundle 7 clipes antigos (farm, entradas, aceno). Eles vinham do **cache incremental** de assets do Gradle (`build/app/intermediates/.../flutter_assets`), que não remove arquivos movidos de pasta. O cache foi tirado do caminho e o APK recompilado. As entradas ficaram certas, mas o arquivo ainda tinha cerca de 4,6 MB de bytes órfãos: o empacotador incremental reaproveita o APK anterior e não compacta o espaço das entradas removidas (exatamente os 4.656.692 B dos clipes movidos). Por isso o APK entregue foi refeito a partir de um **checkout limpo do commit** (`git archive`). É o arquivo listado acima, com as mesmas entradas e 4,6 MB menor.
- **Regra adotada.**
  - Cada entrega tem um nome próprio fora de `build/`.
  - Cada entrega é verificada pelo manifesto e pelo conteúdo, nunca pelo comando.
  - Cada entrega é compilada de um checkout limpo do commit.

## Comando usado

```
flutter build apk --profile -t lib/main_aurudo_fase9.dart --dart-define=AURUDO2_LAB=true --android-project-arg aurudoLab=true --target-platform android-arm64 --build-name=1.5.1-aurudolab-f10 --build-number=18
```
