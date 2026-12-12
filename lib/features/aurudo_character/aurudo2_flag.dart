import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Aurudo 2.0 nos palcos de resultado e conquistas.
///
/// Ligado por padrão no Android e no iOS, sem nenhum define no build. Na web fica o Aurudo
/// anterior (o player com alfa empilhado não roda lá). `--dart-define=AURUDO2=false` desliga no
/// build inteiro, como rollback de versão; [enabled] alterna em tempo real (laboratório).
abstract final class Aurudo2Flag {
  static const available =
      !kIsWeb && bool.fromEnvironment('AURUDO2', defaultValue: true);

  static final enabled = ValueNotifier<bool>(true);

  static bool get on => available && enabled.value;
}

/// Escolhe entre o Aurudo anterior ([legacy]) e o 2.0 ([next]) pela [Aurudo2Flag]. Com a flag
/// indisponível (web ou `AURUDO2=false`) devolve só o [legacy], sem nem ouvir a flag.
class Aurudo2Switch extends StatelessWidget {
  const Aurudo2Switch({required this.legacy, required this.next, super.key});

  final WidgetBuilder legacy;
  final WidgetBuilder next;

  @override
  Widget build(BuildContext context) {
    if (!Aurudo2Flag.available) return legacy(context);
    return ValueListenableBuilder<bool>(
      valueListenable: Aurudo2Flag.enabled,
      builder: (context, on, _) => on ? next(context) : legacy(context),
    );
  }
}
