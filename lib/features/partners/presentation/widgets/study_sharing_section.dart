import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/age/presentation/pages/guardian_request_page.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/features/partners/domain/study_sharing.dart';
import 'package:aura/features/partners/presentation/cubit/study_sharing_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// "Acompanhamento pelo professor" em Minha conta (só com professor vinculado; o vínculo é escolhido no cartão
/// "Professor"). Três coisas SEPARADAS: autorização de uso do app, autorização do responsável para compartilhar
/// (menor) e o consentimento do aluno (liga/desliga aqui). A regra é do banco; aqui só a interface:
/// adulto autoriza por si; menor pede ao RESPONSÁVEL (mesmo pedido da conta, página pública /responsavel).
class StudySharingSection extends StatefulWidget {
  const StudySharingSection({super.key, this.cubit, this.onRequestGuardian});

  /// Injetáveis para teste; em produção vêm do `sl`.
  final StudySharingCubit? cubit;
  final Future<void> Function(BuildContext context)? onRequestGuardian;

  @override
  State<StudySharingSection> createState() => _StudySharingSectionState();
}

class _StudySharingSectionState extends State<StudySharingSection> {
  // Sem o repositório registrado (testes de outras telas) a seção simplesmente não existe.
  late final StudySharingCubit _cubit =
      widget.cubit ??
      (StudySharingCubit(
        sl.isRegistered<StudySharingRepository>() ? sl<StudySharingRepository>() : const _NoRepo(),
        ageNow: () => sl.isRegistered<AccessCubit>() ? sl<AccessCubit>().state.age : null,
      )..load());

  @override
  void dispose() {
    if (widget.cubit == null) _cubit.close();
    super.dispose();
  }

  Future<void> _requestGuardian() async {
    if (widget.onRequestGuardian != null) {
      await widget.onRequestGuardian!(context);
    } else {
      await showGuardianRequestSheet(context, ownEmail: sl<AuthRepository>().currentUser?.email);
      if (sl.isRegistered<AccessCubit>()) await sl<AccessCubit>().refreshAge();
    }
    await _cubit.load();
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _toggle(bool on, String Function(String, String, String) pick) async {
    final ok = await _cubit.setSharing(on);
    if (!mounted) return;
    _toast(
      !ok
          ? pick('Não foi possível alterar.', 'Could not change it.', 'No se pudo cambiar.')
          : on
          ? pick('Acompanhamento ativado.', 'Monitoring enabled.', 'Acompañamiento activado.')
          : pick('Acompanhamento desativado.', 'Monitoring disabled.', 'Acompañamiento desactivado.'),
    );
  }

  Future<void> _authorizeAdult(String Function(String, String, String) pick) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(pick('Autorizar acompanhamento', 'Authorize monitoring', 'Autorizar acompañamiento')),
        content: Text(_whatShared(pick)),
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
    final ok = await _cubit.authorizeAdult();
    if (!mounted) return;
    _toast(
      ok
          ? pick('Acompanhamento autorizado.', 'Monitoring authorized.', 'Acompañamiento autorizado.')
          : pick(
              'Não foi possível autorizar. Se você é menor de 18 anos, peça ao seu responsável.',
              'Could not authorize. If you are under 18, ask your guardian.',
              'No se pudo autorizar. Si eres menor de 18 años, pide a tu responsable.',
            ),
    );
  }

  String _whatShared(String Function(String, String, String) pick) => pick(
    'O que o professor vê quando está ligado: seu nome e suas estatísticas de estudo. Desligado, ele vê só o status de assinatura. Você pode desligar quando quiser.',
    'What your teacher sees when it is on: your name and study statistics. When off, they only see subscription status. You can turn it off any time.',
    'Lo que ve tu profesor cuando está activo: tu nombre y tus estadísticas de estudio. Desactivado, solo ve el estado de suscripción. Puedes desactivarlo cuando quieras.',
  );

  void _showWhat(String Function(String, String, String) pick, bool needsGuardian) => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(pick('O que é compartilhado', 'What is shared', 'Qué se comparte')),
      content: Text(
        '${_whatShared(pick)}\n\n${pick(
          'São três coisas separadas: a autorização de uso do app, a autorização para compartilhar${needsGuardian ? ' (dada pelo seu responsável)' : ''} e a sua escolha de ligar ou desligar.',
          'Three separate things: authorization to use the app, authorization to share${needsGuardian ? ' (given by your guardian)' : ''}, and your choice to turn it on or off.',
          'Son tres cosas separadas: la autorización de uso de la app, la autorización para compartir${needsGuardian ? ' (dada por tu responsable)' : ''} y tu decisión de activarlo o desactivarlo.',
        )}',
      ),
      actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(MaterialLocalizations.of(ctx).okButtonLabel))],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    String pick(String pt, String en, String es) => switch (language) {
      AppLanguage.portuguese => pt,
      AppLanguage.english => en,
      AppLanguage.spanish => es,
    };
    return BlocBuilder<StudySharingCubit, StudySharingState>(
      bloc: _cubit,
      builder: (context, st) {
        final v = st.view;
        if (v == null || v.phase == SharingPhase.noTeacher) return const SizedBox.shrink();
        final String subtitle;
        final String actionLabel;
        final VoidCallback action;
        switch (v.phase) {
          case SharingPhase.active:
            subtitle = pick('Ativo: seu professor vê seu nome e suas estatísticas de estudo.', 'On: your teacher sees your name and study statistics.', 'Activo: tu profesor ve tu nombre y tus estadísticas de estudio.');
            actionLabel = pick('Desativar', 'Turn off', 'Desactivar');
            action = () => _toggle(false, pick);
          case SharingPhase.authorizedOff:
            subtitle = pick('Autorizado, mas desativado. O professor vê só o status de assinatura.', 'Authorized but off. The teacher only sees subscription status.', 'Autorizado pero desactivado. El profesor solo ve el estado de suscripción.');
            actionLabel = pick('Ativar', 'Turn on', 'Activar');
            action = () => _toggle(true, pick);
          case SharingPhase.pending:
            subtitle = pick('Aguardando o responsável (${v.maskedEmail ?? ''}).', 'Waiting for your guardian (${v.maskedEmail ?? ''}).', 'Esperando al responsable (${v.maskedEmail ?? ''}).');
            actionLabel = pick('Reenviar', 'Resend', 'Reenviar');
            action = _requestGuardian;
          case SharingPhase.expired:
            subtitle = pick('O pedido venceu sem resposta. Peça de novo ao responsável.', 'The request expired without an answer. Ask your guardian again.', 'La solicitud venció sin respuesta. Pídelo de nuevo al responsable.');
            actionLabel = pick('Pedir de novo', 'Ask again', 'Pedir de nuevo');
            action = _requestGuardian;
          case SharingPhase.revoked:
            subtitle = pick('A autorização do responsável foi revogada. Peça de novo para voltar a compartilhar.', 'The guardian\'s authorization was revoked. Ask again to share again.', 'La autorización del responsable fue revocada. Pídela de nuevo para volver a compartir.');
            actionLabel = pick('Pedir de novo', 'Ask again', 'Pedir de nuevo');
            action = _requestGuardian;
          case SharingPhase.needsAuthorization:
          case SharingPhase.noTeacher:
            subtitle = v.needsGuardian
                ? pick('Desligado. Compartilhar depende da autorização do seu responsável.', 'Off. Sharing depends on your guardian\'s authorization.', 'Desactivado. Compartir depende de la autorización de tu responsable.')
                : pick('Desligado. O professor vê só o status de assinatura.', 'Off. The teacher only sees subscription status.', 'Desactivado. El profesor solo ve el estado de suscripción.');
            actionLabel = v.needsGuardian ? pick('Pedir ao responsável', 'Ask guardian', 'Pedir al responsable') : pick('Autorizar', 'Authorize', 'Autorizar');
            action = v.needsGuardian ? _requestGuardian : () => _authorizeAdult(pick);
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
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
                          Text(subtitle, key: const Key('sharing-subtitle'), style: TextStyle(fontSize: 12.5, color: context.colors.textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
                Wrap(
                  alignment: WrapAlignment.end,
                  children: [
                    TextButton(key: const Key('sharing-what'), onPressed: () => _showWhat(pick, v.needsGuardian), child: Text(pick('O que é compartilhado', 'What is shared', 'Qué se comparte'))),
                    TextButton(key: const Key('sharing-action'), onPressed: st.busy ? null : action, child: Text(actionLabel)),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NoRepo implements StudySharingRepository {
  const _NoRepo();
  @override
  Future<Map<String, dynamic>?> load() async => null;
  @override
  Future<bool> setSharing(bool on) async => false;
  @override
  Future<bool> authorizeAdult() async => false;
}
