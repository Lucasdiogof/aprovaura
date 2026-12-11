import 'package:material_ui/material_ui.dart';

/// Aurudo 2.0 nas telas reais (fase 9, experimental).
///
/// Só existe em builds de teste: `--dart-define=AURUDO2_LAB=true` (o laboratório isolado). Sem a
/// definição, [available] é constante falsa e todo ramo do Aurudo 2.0 sai do build publicado: a
/// experiência de produção não muda. Mesmo no laboratório começa desligado; [enabled] alterna em
/// tempo real entre o Aurudo atual e o 2.0 (rollback imediato).
abstract final class Aurudo2Flag {
  static const available = bool.fromEnvironment('AURUDO2_LAB');

  static final enabled = ValueNotifier<bool>(false);

  static bool get on => available && enabled.value;
}

/// Escolhe entre o Aurudo atual ([legacy]) e o 2.0 ([next]) pela [Aurudo2Flag]. Fora dos builds
/// de teste devolve só o [legacy], sem nem ouvir a flag.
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
