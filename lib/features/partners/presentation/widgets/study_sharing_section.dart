import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/partners/domain/study_sharing.dart';
import 'package:aura/features/partners/presentation/cubit/study_sharing_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// "Acompanhamento pelo professor" em Minha conta (só com professor vinculado; o vínculo é escolhido no cartão
/// "Professor"). O aluno liga ou desliga: ligado, o professor vê nome e estatísticas de estudo.
class StudySharingSection extends StatefulWidget {
  const StudySharingSection({super.key, this.cubit});

  /// Injetável para teste; em produção vem do `sl`.
  final StudySharingCubit? cubit;

  @override
  State<StudySharingSection> createState() => _StudySharingSectionState();
}

class _StudySharingSectionState extends State<StudySharingSection> {
  // Sem o repositório registrado (testes de outras telas) a seção simplesmente não existe.
  late final StudySharingCubit _cubit =
      widget.cubit ??
      (StudySharingCubit(
        sl.isRegistered<StudySharingRepository>()
            ? sl<StudySharingRepository>()
            : const _NoRepo(),
      )..load());

  @override
  void dispose() {
    if (widget.cubit == null) _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleCubit>().state;
    String pick(String pt, String en, String es) => switch (lang) {
      AppLanguage.portuguese => pt,
      AppLanguage.english => en,
      AppLanguage.spanish => es,
    };
    return BlocConsumer<StudySharingCubit, StudySharingState>(
      bloc: _cubit,
      listenWhen: (a, b) => b.failed && !a.failed,
      listener: (context, st) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            pick(
              'Não foi possível salvar. Tente de novo.',
              'Could not save. Try again.',
              'No se pudo guardar. Inténtalo de nuevo.',
            ),
          ),
        ),
      ),
      builder: (context, st) {
        final v = st.view;
        if (v == null || v.phase == SharingPhase.noTeacher)
          return const SizedBox.shrink();
        final on = v.phase == SharingPhase.active;
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Container(
            key: const Key('study-sharing-card'),
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.colors.border),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.visibility_outlined,
                  color: context.colors.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pick(
                          'Acompanhamento pelo professor',
                          'Teacher monitoring',
                          'Acompañamiento del profesor',
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      Text(
                        on
                            ? pick(
                                'Ligado: seu professor vê seu nome e suas estatísticas de estudo.',
                                'On: your teacher sees your name and study statistics.',
                                'Activado: tu profesor ve tu nombre y tus estadísticas de estudio.',
                              )
                            : pick(
                                'Desligado: seu professor vê só o status da assinatura.',
                                'Off: your teacher only sees your subscription status.',
                                'Desactivado: tu profesor solo ve el estado de la suscripción.',
                              ),
                        key: const Key('sharing-subtitle'),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: context.colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  key: const Key('sharing-switch'),
                  value: on,
                  onChanged: st.busy ? null : (x) => _cubit.setSharing(x),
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
}
