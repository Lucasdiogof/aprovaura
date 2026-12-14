import 'package:material_ui/material_ui.dart';

/// Botão de voltar do app: anel em degradê roxo→ciano da marca, centro branco
/// e seta roxa no tema claro; no escuro, o inverso (centro escuro, seta clara).
class AppBackButton extends StatelessWidget {
  const AppBackButton({this.onPressed, this.size = 30, super.key});

  final VoidCallback? onPressed;
  final double size;

  static const _ring = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF9B3DFF), Color(0xFF19D3F3)],
  );

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: MaterialLocalizations.of(context).backButtonTooltip,
      child: Container(
        padding: const EdgeInsets.all(1.8),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: _ring,
        ),
        child: Material(
          color: dark ? const Color(0xFF12182B) : Colors.white,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed ?? () => Navigator.of(context).maybePop(),
            child: SizedBox.square(
              dimension: size - 3.6,
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: size * 0.5,
                color: dark ? const Color(0xFFC4A1FF) : const Color(0xFF8B3DFF),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
