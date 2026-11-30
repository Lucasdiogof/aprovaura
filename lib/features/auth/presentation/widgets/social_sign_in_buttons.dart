import 'package:aura/features/auth/domain/entities/social_auth.dart';
import 'package:aura/features/auth/l10n/auth_strings.dart';
import 'package:aura/features/auth/presentation/widgets/auth_layout.dart';
import 'package:aura/features/auth/presentation/widgets/auth_palette.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Marca "G" do Google (cores oficiais, 48x48).
const _googleG =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">'
    '<path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/>'
    '<path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/>'
    '<path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/>'
    '<path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/>'
    '</svg>';

/// Logo da Apple (simple-icons, CC0), 24x24; preenchido com a cor do texto do botão.
const _appleLogo =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path fill="#COLOR#" d="M12.152 6.896c-.948 0-2.415-1.078-3.96-1.04-2.04.027-3.91 1.183-4.961 3.014-2.117 3.675-.546 9.103 1.519 12.09 1.013 1.454 2.208 3.09 3.792 3.039 1.52-.065 2.09-.987 3.935-.987 1.831 0 2.35.987 3.96.948 1.637-.026 2.676-1.48 3.676-2.948 1.156-1.688 1.636-3.325 1.662-3.415-.039-.013-3.182-1.221-3.22-4.857-.026-3.04 2.48-4.494 2.597-4.559-1.429-2.09-3.623-2.324-4.39-2.376-2-.156-3.675 1.09-4.61 1.09zM15.53 3.83c.843-1.012 1.4-2.427 1.245-3.83-1.207.052-2.662.805-3.532 1.818-.78.896-1.454 2.338-1.273 3.714 1.338.104 2.715-.688 3.559-1.701"/></svg>';

/// "Continuar com Google" e "Continuar com Apple", no padrão dos dois provedores
/// (Google: fundo claro/escuro com contorno; Apple: botão oficial preto/branco),
/// na altura e no raio dos botões do app. [onPressed] null = desabilitado (carregando).
class SocialSignInButtons extends StatelessWidget {
  const SocialSignInButtons({
    required this.strings,
    required this.layout,
    required this.onPressed,
    super.key,
  });

  final AuthStrings strings;
  final AuthLayout layout;
  final void Function(SocialProvider provider)? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = AuthPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(AuthLayout.buttonRadius);
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Divider(color: palette.cardBorder)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  strings.orDivider,
                  style: TextStyle(fontSize: 12.5, color: palette.promptText),
                ),
              ),
              Expanded(child: Divider(color: palette.cardBorder)),
            ],
          ),
          const SizedBox(height: 14),
          Semantics(
            button: true,
            enabled: enabled,
            label: strings.continueWithGoogle,
            excludeSemantics: true,
            child: Material(
              color: dark ? const Color(0xFF131314) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: BorderSide(
                  color: dark
                      ? const Color(0xFF8E918F)
                      : const Color(0xFF747775),
                ),
              ),
              child: InkWell(
                borderRadius: radius,
                onTap: enabled ? () => onPressed!(SocialProvider.google) : null,
                child: SizedBox(
                  height: layout.buttonHeight,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SvgPicture.string(_googleG, width: 20, height: 20),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          strings.continueWithGoogle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: layout.buttonTextSize,
                            fontWeight: FontWeight.w500,
                            color: dark
                                ? const Color(0xFFE3E3E3)
                                : const Color(0xFF1F1F1F),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (kAppleSignInEnabled) ...[
            const SizedBox(height: 10),
            Semantics(
              button: true,
              enabled: enabled,
              label: strings.continueWithApple,
              excludeSemantics: true,
              child: Material(
                // Apple HIG: botão preto com texto branco; no tema escuro, branco com texto preto.
                color: dark ? Colors.white : Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: radius,
                  side: BorderSide(color: dark ? Colors.white : Colors.black),
                ),
                child: InkWell(
                  borderRadius: radius,
                  onTap: enabled
                      ? () => onPressed!(SocialProvider.apple)
                      : null,
                  child: SizedBox(
                    height: layout.buttonHeight,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.string(
                          _appleLogo.replaceFirst(
                            '#COLOR#',
                            dark ? '#000000' : '#FFFFFF',
                          ),
                          width: 20,
                          height: 20,
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            strings.continueWithApple,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: layout.buttonTextSize,
                              fontWeight: FontWeight.w500,
                              color: dark ? Colors.black : Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
