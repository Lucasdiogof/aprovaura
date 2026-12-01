import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/age/presentation/pages/guardian_request_page.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// "Acompanhamento pelo professor" em Minha conta (só para quem tem professor vinculado). Todas as idades:
/// adulto autoriza por si; menor pede a autorização do RESPONSÁVEL pelo cadastro assistido (Edge Function
/// guardian-authorization + página pública única /responsavel). A regra é do banco; aqui só a interface.
class StudySharingSection extends StatefulWidget {
  const StudySharingSection({super.key});

  @override
  State<StudySharingSection> createState() => _StudySharingSectionState();
}

class _StudySharingSectionState extends State<StudySharingSection> {
  Map<String, dynamic>? _s;
  bool _busy = false;
  SupabaseClient get _db => sl<SupabaseClient>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _db.rpc<dynamic>('get_my_sharing_authorization');
      if (mounted && r is Map) setState(() => _s = Map<String, dynamic>.from(r));
    } catch (_) {
      // sem rede ou servidor antigo: a seção simplesmente não aparece
    }
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _run(Future<void> Function() op, String okMsg, String failMsg) async {
    setState(() => _busy = true);
    try {
      await op();
      if (mounted) _toast(okMsg);
    } catch (_) {
      if (mounted) _toast(failMsg);
    }
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _toggle(bool on, String Function(String, String, String) pick) => _run(
    () => _db.rpc<dynamic>('set_study_sharing', params: {'p_granted': on, 'p_version': 'app-v1'}),
    on
        ? pick('Acompanhamento ativado.', 'Monitoring enabled.', 'Acompañamiento activado.')
        : pick('Acompanhamento desativado.', 'Monitoring disabled.', 'Acompañamiento desactivado.'),
    pick('Não foi possível alterar.', 'Could not change it.', 'No se pudo cambiar.'),
  );

  /// Menor (exige o responsável pelo cadastro assistido): o pedido é o MESMO da conta (e-mail do responsável,
  /// página única /responsavel). Adulto: autoriza por si, sem ocupar o responsável.
  Future<void> _authorize(String Function(String, String, String) pick) async {
    final age = sl.isRegistered<AccessCubit>() ? sl<AccessCubit>().state.age : null;
    if (age?.needsShare == true) {
      await showGuardianRequestSheet(context, ownEmail: sl<AuthRepository>().currentUser?.email);
      if (sl.isRegistered<AccessCubit>()) await sl<AccessCubit>().refreshAge();
      await _load();
      return;
    }
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(pick('Autorizar acompanhamento', 'Authorize monitoring', 'Autorizar acompañamiento')),
        content: Text(pick(
          'Seu professor poderá ver seu nome e suas estatísticas de estudo. Você pode desligar quando quiser.',
          'Your teacher will be able to see your name and study statistics. You can turn it off any time.',
          'Tu profesor podrá ver tu nombre y tus estadísticas de estudio. Puedes desactivarlo cuando quieras.',
        )),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
          FilledButton(
            key: const Key('sharing-confirm'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(pick('Autorizar', 'Authorize', 'Autorizar')),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    await _run(
      () async {
        await _db.rpc<dynamic>('authorize_adult_sharing', params: {'p_version': 'app-v1'});
      },
      pick('Acompanhamento autorizado.', 'Monitoring authorized.', 'Acompañamiento autorizado.'),
      pick(
        'Não foi possível autorizar. Se você é menor de 18 anos, peça ao seu responsável.',
        'Could not authorize. If you are under 18, ask your guardian.',
        'No se pudo autorizar. Si eres menor de 18 años, pide a tu responsable.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    String pick(String pt, String en, String es) => switch (language) {
      AppLanguage.portuguese => pt,
      AppLanguage.english => en,
      AppLanguage.spanish => es,
    };
    final s = _s;
    if (s == null || s['has_partner'] != true) return const SizedBox.shrink();
    final shares = s['shares'] == true;
    final eligible = s['eligible'] == true;
    final pending = s['pending'] as Map?;
    final String subtitle;
    final String? actionLabel;
    final VoidCallback? action;
    if (shares) {
      subtitle = pick('Ativo: seu professor vê seu nome e suas estatísticas de estudo.', 'On: your teacher sees your name and study statistics.', 'Activo: tu profesor ve tu nombre y tus estadísticas de estudio.');
      actionLabel = pick('Desativar', 'Turn off', 'Desactivar');
      action = () => _toggle(false, pick);
    } else if (eligible) {
      subtitle = pick('Autorizado, mas desativado. O professor vê só o status de assinatura.', 'Authorized but off. The teacher only sees subscription status.', 'Autorizado pero desactivado. El profesor solo ve el estado de suscripción.');
      actionLabel = pick('Ativar', 'Turn on', 'Activar');
      action = () => _toggle(true, pick);
    } else if (pending != null) {
      subtitle = pick('Aguardando o responsável (${pending['email_masked']}).', 'Waiting for your guardian (${pending['email_masked']}).', 'Esperando al responsable (${pending['email_masked']}).');
      actionLabel = pick('Reenviar', 'Resend', 'Reenviar');
      action = () => _authorize(pick);
    } else {
      subtitle = pick('Desligado. O professor vê só o status de assinatura.', 'Off. The teacher only sees subscription status.', 'Desactivado. El profesor solo ve el estado de suscripción.');
      actionLabel = pick('Autorizar', 'Authorize', 'Autorizar');
      action = () => _authorize(pick);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        key: const Key('study-sharing-card'),
        padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.colors.border),
        ),
        child: Row(
          children: [
            Icon(Icons.visibility_outlined, color: context.colors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pick('Acompanhamento pelo professor', 'Teacher monitoring', 'Acompañamiento del profesor'),
                    style: TextStyle(fontWeight: FontWeight.w700, color: context.colors.textPrimary),
                  ),
                  Text(subtitle, style: TextStyle(fontSize: 12.5, color: context.colors.textSecondary)),
                ],
              ),
            ),
            TextButton(key: const Key('sharing-action'), onPressed: _busy ? null : action, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
