import 'package:material_ui/material_ui.dart';

/// Botão de voltar do app: anel em degradê roxo→ciano da marca, centro branco
/// e seta roxa no tema claro; no escuro, o inverso (centro escuro, seta clara).
class AppBackButton extends StatelessWidget {
  const AppBackButton({this.onPressed, this.size = 30, super.key});

  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) => AppRingButton(
    label: MaterialLocalizations.of(context).backButtonTooltip,
    onTap: onPressed ?? () => Navigator.of(context).maybePop(),
    size: size,
    child: Icon(Icons.arrow_back_ios_new_rounded, size: size * 0.5),
  );
}

/// O anel em degradê do botão de voltar, com qualquer ícone (ou foto) dentro.
class AppRingButton extends StatelessWidget {
  const AppRingButton({
    required this.label,
    required this.onTap,
    required this.size,
    required this.child,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final double size;
  final Widget child;

  static const _width = 1.8;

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
      label: label,
      child: Container(
        padding: const EdgeInsets.all(_width),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: _ring,
        ),
        child: Material(
          color: dark ? const Color(0xFF12182B) : Colors.white,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox.square(
              dimension: size - 2 * _width,
              child: IconTheme.merge(
                data: IconThemeData(
                  color: dark
                      ? const Color(0xFFC4A1FF)
                      : const Color(0xFF8B3DFF),
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
