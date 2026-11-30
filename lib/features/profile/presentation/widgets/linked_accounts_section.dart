import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/auth/domain/entities/social_auth.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/shared/widgets/app_info_bottom_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// "Contas conectadas": vincula Google/Apple à conta JÁ logada (linkIdentity do Supabase).
/// É o caminho seguro quando o e-mail do provedor é diferente do cadastrado
/// (ex.: "Ocultar meu e-mail" da Apple): o ID, o histórico e o Premium continuam os mesmos.
class LinkedAccountsSection extends StatefulWidget {
  const LinkedAccountsSection({super.key});

  @override
  State<LinkedAccountsSection> createState() => _LinkedAccountsSectionState();
}

class _LinkedAccountsSectionState extends State<LinkedAccountsSection>
    with WidgetsBindingObserver {
  AuthRepository? get _repo => sl.isRegistered<AuthRepository>() ? sl<AuthRepository>() : null;
  SocialProvider? _busy;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Voltou do navegador do provedor: relê as identidades (e destrava o botão).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    Future<void>.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _busy = null);
    });
  }

  Future<void> _link(SocialProvider p, String failure) async {
    setState(() => _busy = p);
    final result = await _repo!.linkSocial(p);
    if (!mounted) return;
    switch (result) {
      case Error(:final failure):
        setState(() => _busy = null);
        await AppInfoBottomSheet.showError(
          context,
          description: failure.message,
        );
      case Success(:final data) when data == SocialOutcome.cancelled:
        setState(() => _busy = null);
      case Success():
        break; // o navegador abriu; o retorno atualiza a lista
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = _repo;
    if (repo == null) return const SizedBox.shrink();
    final lang = context.watch<LocaleCubit>().state;
    final linked = repo.linkedProviders;
    String pick(String pt, String en, String es) => switch (lang) {
      AppLanguage.portuguese => pt,
      AppLanguage.english => en,
      AppLanguage.spanish => es,
    };
    Widget row(SocialProvider p, String name) {
      final id = p == SocialProvider.google ? 'google' : 'apple';
      final done = linked.contains(id);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: TextStyle(color: context.colors.textPrimary),
              ),
            ),
            if (done)
              Text(
                pick('Conectado', 'Connected', 'Conectado'),
                style: TextStyle(color: context.colors.textSecondary),
              )
            else
              TextButton(
                onPressed: _busy == null ? () => _link(p, name) : null,
                child: Text(pick('Conectar', 'Connect', 'Conectar')),
              ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            pick(
              'Contas conectadas',
              'Connected accounts',
              'Cuentas conectadas',
            ),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            pick(
              kAppleSignInEnabled ? 'Conecte para entrar também com Google ou Apple, mantendo seu histórico e seu plano.' : 'Conecte para entrar também com Google, mantendo seu histórico e seu plano.',
              kAppleSignInEnabled ? 'Connect to also sign in with Google or Apple, keeping your history and plan.' : 'Connect to also sign in with Google, keeping your history and plan.',
              kAppleSignInEnabled ? 'Conecta para entrar también con Google o Apple, manteniendo tu historial y tu plan.' : 'Conecta para entrar también con Google, manteniendo tu historial y tu plan.',
            ),
            style: TextStyle(
              fontSize: 12.5,
              color: context.colors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          row(SocialProvider.google, 'Google'),
          if (kAppleSignInEnabled) row(SocialProvider.apple, 'Apple'),
        ],
      ),
    );
  }
}
