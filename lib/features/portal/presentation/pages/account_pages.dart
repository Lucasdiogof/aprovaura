import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/portal/data/portal_api.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';
import 'package:aura/features/portal/presentation/pages/portal_gate.dart';
import 'package:aura/features/portal/presentation/widgets/account_menu.dart';
import 'package:aura/features/portal/presentation/widgets/portal_widgets.dart';
import 'package:aura/shared/utils/validators.dart';

const _maxPanel = 720.0;

// ───────────────────────── Meu perfil ─────────────────────────

/// Perfil de quem está logado (administrador ou professor parceiro). Edita só nome e idioma:
/// papel, parceria, comissão e permissões são somente leitura (e o banco só grava o nome do próprio usuário).
class MyProfilePage extends StatelessWidget {
  const MyProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    final api = context.read<PortalApi>();
    final admin =
        context.select((PortalSession s) => s.state.role) == PortalRole.admin;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(
          title: t('Meu perfil', 'My profile', 'Mi perfil'),
          subtitle: t(
            'Seus dados de acesso ao portal',
            'Your portal access details',
            'Tus datos de acceso al portal',
          ),
        ),
        Loader<Map<String, dynamic>>(
          loader: () async {
            final me = await api.me();
            Map<String, dynamic>? partner;
            if (!admin) {
              try {
                partner = await api.partnerMe();
              } catch (_) {}
            }
            return {'me': me, 'partner': partner};
          },
          builder: (context, data, _) => Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxPanel),
              child: _ProfileBody(
                admin: admin,
                me: Map<String, dynamic>.from(data['me'] as Map),
                partner: data['partner'] == null
                    ? null
                    : Map<String, dynamic>.from(data['partner'] as Map),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileBody extends StatefulWidget {
  const _ProfileBody({
    required this.admin,
    required this.me,
    required this.partner,
  });
  final bool admin;
  final Map<String, dynamic> me;
  final Map<String, dynamic>? partner;

  @override
  State<_ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends State<_ProfileBody> {
  late final TextEditingController _name;
  late String _saved;
  bool _saving = false;
  String? _error;
  bool _ok = false;

  @override
  void initState() {
    super.initState();
    _saved = context.read<PortalSession>().state.name ?? '';
    _name = TextEditingController(text: _saved)
      ..addListener(
        () => setState(() {
          _error = null;
          _ok = false;
        }),
      );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String get _trimmed => _name.text.trim();
  bool get _valid => _trimmed.length >= 2 && _trimmed.length <= 80;
  bool get _dirty => _trimmed != _saved;

  Future<void> _save() async {
    if (!_valid || !_dirty || _saving) return;
    final t = PortalStrings.read(context);
    final session = context.read<PortalSession>();
    final api = context.read<PortalApi>();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final name = await api.updateMyName(_trimmed);
      session.setName(name);
      if (!mounted) return;
      setState(() {
        _saved = name;
        _name.text = name;
        _saving = false;
        _ok = true;
      });
    } on PortalException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.code == '22023'
            ? t(
                'O nome precisa ter entre 2 e 80 caracteres.',
                'The name must be 2 to 80 characters long.',
                'El nombre debe tener entre 2 y 80 caracteres.',
              )
            : t(
                'Não foi possível salvar agora. Tente de novo.',
                'Could not save right now. Please try again.',
                'No se pudo guardar ahora. Inténtalo de nuevo.',
              );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    final c = context.colors;
    final email = context.select((PortalSession s) => s.state.email);
    final liveName = context.select((PortalSession s) => s.state.name);
    final language = context.watch<LocaleCubit>().state;
    final partner = widget.partner;
    final hasAccess = widget.me['has_access'] == true;
    final until = t.parse(widget.me['access_until']);
    final indefinite = widget.me['indefinite'] == true;

    final partnerStatus = partner == null
        ? null
        : switch ('${partner['status']}') {
            'active' => (t('Ativa', 'Active', 'Activa'), Tone.good),
            'suspended' => (t('Suspensa', 'Suspended', 'Suspendida'), Tone.bad),
            'ended' => (t('Encerrada', 'Ended', 'Terminada'), Tone.bad),
            _ => (t('Pendente', 'Pending', 'Pendiente'), Tone.warn),
          };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Panel(
          child: Row(
            children: [
              PortalAvatar(name: liveName, email: email, radius: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (liveName ?? '').isNotEmpty ? liveName! : (email ?? ''),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    StatusBadge(
                      widget.admin
                          ? t('Administrador', 'Administrator', 'Administrador')
                          : t(
                              'Professor parceiro',
                              'Partner teacher',
                              'Profesor asociado',
                            ),
                      tone: Tone.info,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: kCardGap),
        Panel(
          title: t('Dados pessoais', 'Personal details', 'Datos personales'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _name,
                enabled: !_saving,
                maxLength: 80,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.name],
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: t('Nome completo', 'Full name', 'Nombre completo'),
                  counterText: '',
                  errorText: _name.text.isNotEmpty && !_valid
                      ? t(
                          'Use de 2 a 80 caracteres.',
                          'Use 2 to 80 characters.',
                          'Usa de 2 a 80 caracteres.',
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: ValueKey('email-$email'),
                initialValue: email ?? '',
                readOnly: true,
                enableInteractiveSelection: true,
                decoration: InputDecoration(
                  labelText: t('E-mail', 'Email', 'Correo electrónico'),
                  helperText: t(
                    'O e-mail é a sua identificação de acesso e não pode ser alterado aqui.',
                    'Your email is your sign-in identity and cannot be changed here.',
                    'Tu correo es tu identificación de acceso y no se puede cambiar aquí.',
                  ),
                  helperMaxLines: 2,
                  suffixIcon: Icon(
                    LucideIcons.lock,
                    size: 16,
                    color: c.textSecondary,
                  ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(_error!, style: TextStyle(color: c.error)),
                  ),
                ),
              if (_ok)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Semantics(
                    liveRegion: true,
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.circleCheck,
                          size: 18,
                          color: c.success,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            t(
                              'Nome atualizado.',
                              'Name updated.',
                              'Nombre actualizado.',
                            ),
                            style: TextStyle(color: c.success),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _valid && _dirty && !_saving ? _save : null,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        t(
                          'Salvar alterações',
                          'Save changes',
                          'Guardar cambios',
                        ),
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: kCardGap),
        Panel(
          title: t('Conta e acesso', 'Account and access', 'Cuenta y acceso'),
          child: Column(
            children: [
              KeyValue(
                t('Tipo de conta', 'Account type', 'Tipo de cuenta'),
                Text(
                  widget.admin
                      ? t('Administrador', 'Administrator', 'Administrador')
                      : t(
                          'Professor parceiro',
                          'Partner teacher',
                          'Profesor asociado',
                        ),
                ),
              ),
              if (partnerStatus != null)
                KeyValue(
                  t(
                    'Status da parceria',
                    'Partnership status',
                    'Estado de la alianza',
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: StatusBadge(
                      partnerStatus.$1,
                      tone: partner!['active'] == true
                          ? Tone.good
                          : partnerStatus.$2,
                    ),
                  ),
                ),
              KeyValue(
                t('Premium', 'Premium', 'Premium'),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusBadge(
                        hasAccess
                            ? t('Ativo', 'Active', 'Activo')
                            : t('Inativo', 'Inactive', 'Inactivo'),
                        tone: hasAccess ? Tone.good : Tone.neutral,
                      ),
                      if (hasAccess)
                        Text(
                          indefinite || until == null
                              ? t('sem prazo', 'no end date', 'sin plazo')
                              : t(
                                  'até ${t.date(until)}',
                                  'until ${t.date(until)}',
                                  'hasta ${t.date(until)}',
                                ),
                          style: TextStyle(
                            color: c.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              KeyValue(
                t('Idioma', 'Language', 'Idioma'),
                Align(
                  alignment: Alignment.centerLeft,
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<AppLanguage>(
                      value: language,
                      isDense: true,
                      items: [
                        for (final l in AppLanguage.values)
                          DropdownMenuItem(value: l, child: Text(l.label)),
                      ],
                      onChanged: (l) {
                        if (l != null) {
                          context.read<LocaleCubit>().setLanguage(l);
                        }
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  t(
                    'O idioma vale para este navegador ou aparelho.',
                    'The language applies to this browser or device.',
                    'El idioma vale para este navegador o dispositivo.',
                  ),
                  style: TextStyle(color: c.muted, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: kCardGap),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => context.go('/partners/password'),
            icon: const Icon(LucideIcons.keyRound, size: 18),
            label: Text(
              t('Alterar senha', 'Change password', 'Cambiar contraseña'),
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── Alterar senha ─────────────────────────

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  final _show = [false, false, false];
  bool _submitted = false;
  bool _saving = false;
  bool _done = false;
  PasswordFailure? _failure;

  @override
  void initState() {
    super.initState();
    for (final c in [_current, _next, _confirm]) {
      c.addListener(
        () => setState(() {
          _failure = null;
          _done = false;
        }),
      );
    }
  }

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _currentError(PortalStrings t) => _submitted && _current.text.isEmpty
      ? t(
          'Informe a senha atual.',
          'Enter your current password.',
          'Ingresa tu contraseña actual.',
        )
      : null;

  String? _nextError(PortalStrings t) {
    if (_next.text.isEmpty) {
      return _submitted
          ? t(
              'Informe a nova senha.',
              'Enter a new password.',
              'Ingresa la nueva contraseña.',
            )
          : null;
    }
    if (!isValidNewPassword(_next.text)) {
      return t(
        'A nova senha precisa ter pelo menos $minPasswordLength caracteres.',
        'The new password must be at least $minPasswordLength characters.',
        'La nueva contraseña debe tener al menos $minPasswordLength caracteres.',
      );
    }
    if (_current.text.isNotEmpty && _next.text == _current.text) {
      return t(
        'A nova senha precisa ser diferente da atual.',
        'The new password must differ from the current one.',
        'La nueva contraseña debe ser distinta de la actual.',
      );
    }
    return null;
  }

  String? _confirmError(PortalStrings t) =>
      (_confirm.text.isNotEmpty || _submitted) && _confirm.text != _next.text
      ? t(
          'As senhas não coincidem.',
          'The passwords do not match.',
          'Las contraseñas no coinciden.',
        )
      : null;

  Future<void> _submit() async {
    if (_saving) return;
    final t = PortalStrings.read(context);
    setState(() => _submitted = true);
    if (_current.text.isEmpty ||
        _nextError(t) != null ||
        _next.text.isEmpty ||
        _confirmError(t) != null) {
      return;
    }
    final api = context.read<PortalApi>();
    setState(() {
      _saving = true;
      _failure = null;
    });
    try {
      await api.changePassword(current: _current.text, next: _next.text);
      if (!mounted) return;
      // clear() dispara os listeners (que zeram _done): limpa antes e marca o sucesso por último.
      _current.clear();
      _next.clear();
      _confirm.clear();
      setState(() {
        _saving = false;
        _submitted = false;
        _done = true;
      });
    } on PasswordChangeException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failure = e.kind;
      });
    }
  }

  String _failureText(PortalStrings t, PasswordFailure f) => switch (f) {
    PasswordFailure.wrongCurrent => t(
      'A senha atual está incorreta.',
      'The current password is incorrect.',
      'La contraseña actual es incorrecta.',
    ),
    PasswordFailure.weak => t(
      'Essa senha é fraca demais. Use pelo menos $minPasswordLength caracteres.',
      'That password is too weak. Use at least $minPasswordLength characters.',
      'Esa contraseña es demasiado débil. Usa al menos $minPasswordLength caracteres.',
    ),
    PasswordFailure.same => t(
      'A nova senha precisa ser diferente da atual.',
      'The new password must differ from the current one.',
      'La nueva contraseña debe ser distinta de la actual.',
    ),
    PasswordFailure.rateLimited => t(
      'Muitas tentativas. Aguarde alguns minutos e tente de novo.',
      'Too many attempts. Wait a few minutes and try again.',
      'Demasiados intentos. Espera unos minutos e inténtalo de nuevo.',
    ),
    PasswordFailure.network => t(
      'Sem conexão com o servidor. Verifique a internet e tente de novo.',
      'No connection to the server. Check your internet and try again.',
      'Sin conexión con el servidor. Revisa tu internet e inténtalo de nuevo.',
    ),
    PasswordFailure.unknown => t(
      'Não foi possível alterar a senha agora. Tente de novo.',
      'Could not change the password right now. Please try again.',
      'No se pudo cambiar la contraseña ahora. Inténtalo de nuevo.',
    ),
  };

  Widget _field({
    required int i,
    required TextEditingController controller,
    required String label,
    required String? error,
    required List<String> hints,
    required TextInputAction action,
    required PortalStrings t,
    VoidCallback? onSubmit,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(
      controller: controller,
      enabled: !_saving,
      obscureText: !_show[i],
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: hints,
      textInputAction: action,
      onSubmitted: (_) => onSubmit?.call(),
      decoration: InputDecoration(
        labelText: label,
        errorText: error,
        errorMaxLines: 2,
        suffixIcon: IconButton(
          tooltip: _show[i]
              ? t('Ocultar senha', 'Hide password', 'Ocultar contraseña')
              : t('Mostrar senha', 'Show password', 'Mostrar contraseña'),
          icon: Icon(_show[i] ? LucideIcons.eyeOff : LucideIcons.eye, size: 18),
          onPressed: () => setState(() => _show[i] = !_show[i]),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(
          title: t('Alterar senha', 'Change password', 'Cambiar contraseña'),
          subtitle: t(
            'Vale para o portal e para o aplicativo (Android, iOS e Web)',
            'Applies to the portal and the app (Android, iOS and Web)',
            'Vale para el portal y la app (Android, iOS y Web)',
          ),
        ),
        Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Panel(
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _field(
                      i: 0,
                      controller: _current,
                      label: t(
                        'Senha atual',
                        'Current password',
                        'Contraseña actual',
                      ),
                      error: _currentError(t),
                      hints: const [AutofillHints.password],
                      action: TextInputAction.next,
                      t: t,
                    ),
                    _field(
                      i: 1,
                      controller: _next,
                      label: t(
                        'Nova senha',
                        'New password',
                        'Nueva contraseña',
                      ),
                      error: _nextError(t),
                      hints: const [AutofillHints.newPassword],
                      action: TextInputAction.next,
                      t: t,
                    ),
                    _field(
                      i: 2,
                      controller: _confirm,
                      label: t(
                        'Confirmar nova senha',
                        'Confirm new password',
                        'Confirmar nueva contraseña',
                      ),
                      error: _confirmError(t),
                      hints: const [AutofillHints.newPassword],
                      action: TextInputAction.done,
                      onSubmit: _submit,
                      t: t,
                    ),
                    Text(
                      t(
                        'Ao trocar a senha, você continua conectado aqui e as outras sessões (outros navegadores e aparelhos) serão encerradas.',
                        'After changing your password you stay signed in here and your other sessions (other browsers and devices) are signed out.',
                        'Al cambiar la contraseña sigues conectado aquí y las demás sesiones (otros navegadores y dispositivos) se cierran.',
                      ),
                      style: TextStyle(color: c.textSecondary, fontSize: 12.5),
                    ),
                    if (_failure != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Semantics(
                          liveRegion: true,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                LucideIcons.circleAlert,
                                size: 18,
                                color: c.error,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _failureText(t, _failure!),
                                  style: TextStyle(color: c.error),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (_done)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Semantics(
                          liveRegion: true,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                LucideIcons.circleCheck,
                                size: 18,
                                color: c.success,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  t(
                                    'Senha alterada com sucesso. Use a nova senha no próximo acesso.',
                                    'Password changed successfully. Use the new password next time you sign in.',
                                    'Contraseña cambiada con éxito. Usa la nueva contraseña en tu próximo acceso.',
                                  ),
                                  style: TextStyle(color: c.success),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              t(
                                'Alterar senha',
                                'Change password',
                                'Cambiar contraseña',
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
    );
  }
}
