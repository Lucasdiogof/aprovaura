import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/shared/utils/validators.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/app_text_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// "Segurança" de Minha conta: como a pessoa entra (discreto) e Criar/Alterar senha.
/// Quem entrou por Google/Apple cria uma senha opcional na MESMA conta (updateUser do Supabase: mesmo user.id,
/// histórico, Premium e vínculos intactos). Sempre reautentica por código enviado ao e-mail da conta.
class AccountSecuritySection extends StatefulWidget {
  const AccountSecuritySection({super.key});

  @override
  State<AccountSecuritySection> createState() => _AccountSecuritySectionState();
}

class _AccountSecuritySectionState extends State<AccountSecuritySection> {
  AuthRepository get _auth => sl<AuthRepository>();

  String _methods(String Function(String, String, String) pick) {
    final p = _auth.linkedProviders;
    final names = <String>[
      if (p.contains('google')) 'Google',
      if (p.contains('apple')) 'Apple',
      if (_auth.hasPassword)
        pick('e-mail e senha', 'email and password', 'correo y contraseña'),
    ];
    return names.isEmpty
        ? pick('e-mail e senha', 'email and password', 'correo y contraseña')
        : names.join(' · ');
  }

  Future<void> _open() async {
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PasswordSheet(creating: !_auth.hasPassword),
    );
    if (done == true && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    String pick(String pt, String en, String es) => switch (language) {
      AppLanguage.portuguese => pt,
      AppLanguage.english => en,
      AppLanguage.spanish => es,
    };
    final has = _auth.hasPassword;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            pick('Segurança', 'Security', 'Seguridad'),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            pick('Você entra com: ', 'You sign in with: ', 'Entras con: ') +
                _methods(pick),
            style: TextStyle(
              fontSize: 12.5,
              color: context.colors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  has
                      ? pick(
                          'Senha definida',
                          'Password set',
                          'Contraseña definida',
                        )
                      : pick(
                          'Senha opcional: crie para também entrar por e-mail e senha.',
                          'Optional: create a password to also sign in with email and password.',
                          'Opcional: crea una contraseña para entrar también con correo y contraseña.',
                        ),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
              TextButton(
                onPressed: _open,
                child: Text(
                  has
                      ? pick(
                          'Alterar senha',
                          'Change password',
                          'Cambiar contraseña',
                        )
                      : pick(
                          'Criar senha',
                          'Create password',
                          'Crear contraseña',
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PasswordSheet extends StatefulWidget {
  const _PasswordSheet({required this.creating});
  final bool creating;

  @override
  State<_PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends State<_PasswordSheet> {
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _sending = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _send();
    for (final c in [_code, _password, _confirm]) {
      c.addListener(() => setState(() => _error = null));
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    final r = await sl<AuthRepository>().sendReauthenticationCode();
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (r is Error<void>) _error = r.failure.message;
    });
  }

  bool get _valid =>
      _code.text.trim().length >= 6 &&
      isValidNewPassword(_password.text) &&
      _password.text == _confirm.text;

  String _translate(
    String code,
    String Function(String, String, String) pick,
  ) => switch (code) {
    'reauthentication_not_valid' || 'reauthentication_needed' => pick(
      'Código inválido ou vencido. Peça um novo.',
      'Invalid or expired code. Request a new one.',
      'Código inválido o vencido. Pide uno nuevo.',
    ),
    'same_password' => pick(
      'A nova senha precisa ser diferente da atual.',
      'The new password must differ from the current one.',
      'La nueva contraseña debe ser distinta.',
    ),
    'weak_password' => pick(
      'Senha fraca. Use mais caracteres.',
      'Weak password. Use more characters.',
      'Contraseña débil. Usa más caracteres.',
    ),
    _ => code,
  };

  Future<void> _save(String Function(String, String, String) pick) async {
    if (!_valid || _saving) return;
    setState(() => _saving = true);
    final r = await sl<AuthRepository>().setPasswordWithCode(
      newPassword: _password.text,
      code: _code.text,
    );
    if (!mounted) return;
    switch (r) {
      case Success():
        Navigator.of(context).pop(true);
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              pick(
                'Senha salva. Você já pode entrar também por e-mail e senha.',
                'Password saved. You can now also sign in with email and password.',
                'Contraseña guardada. Ya puedes entrar también con correo y contraseña.',
              ),
            ),
          ),
        );
      case Error(:final failure):
        setState(() {
          _saving = false;
          _error = _translate(failure.message, pick);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    String pick(String pt, String en, String es) => switch (language) {
      AppLanguage.portuguese => pt,
      AppLanguage.english => en,
      AppLanguage.spanish => es,
    };
    final mismatch =
        _confirm.text.isNotEmpty && _confirm.text != _password.text;
    final short =
        _password.text.isNotEmpty && !isValidNewPassword(_password.text);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.creating
                  ? pick('Criar senha', 'Create password', 'Crear contraseña')
                  : pick(
                      'Alterar senha',
                      'Change password',
                      'Cambiar contraseña',
                    ),
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              _sending
                  ? pick(
                      'Enviando o código de confirmação…',
                      'Sending the verification code…',
                      'Enviando el código…',
                    )
                  : pick(
                      'Enviamos um código de 6 dígitos ao e-mail da sua conta para confirmar que é você.',
                      'We sent a 6-digit code to your account email to confirm it is you.',
                      'Enviamos un código de 6 dígitos al correo de tu cuenta para confirmar que eres tú.',
                    ),
              style: TextStyle(color: context.colors.textSecondary),
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _code,
              prefixIcon: Icons.pin_outlined,
              hintText: pick('Código', 'Code', 'Código'),
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _password,
              prefixIcon: Icons.lock_outline,
              hintText: pick('Nova senha', 'New password', 'Nueva contraseña'),
              obscureText: true,
              errorText: short
                  ? pick(
                      'Mínimo de $minPasswordLength caracteres.',
                      'At least $minPasswordLength characters.',
                      'Mínimo $minPasswordLength caracteres.',
                    )
                  : null,
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _confirm,
              prefixIcon: Icons.lock_outline,
              hintText: pick(
                'Confirmar senha',
                'Confirm password',
                'Confirmar contraseña',
              ),
              obscureText: true,
              errorText: mismatch
                  ? pick(
                      'As senhas não coincidem.',
                      'Passwords do not match.',
                      'Las contraseñas no coinciden.',
                    )
                  : null,
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  _error!,
                  style: TextStyle(color: context.colors.error, fontSize: 13),
                ),
              ),
            const SizedBox(height: 16),
            AppButton(
              label: pick(
                'Salvar senha',
                'Save password',
                'Guardar contraseña',
              ),
              isLoading: _saving,
              onPressed: _valid && !_saving ? () => _save(pick) : null,
            ),
            TextButton(
              onPressed: _sending || _saving ? null : _send,
              child: Text(
                pick('Reenviar código', 'Resend code', 'Reenviar código'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
