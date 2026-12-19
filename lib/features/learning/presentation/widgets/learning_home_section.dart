import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' hide StepState;
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/l10n/learning_strings.dart';
import 'package:aura/features/learning/presentation/cubit/continue_learning_cubit.dart';
import 'package:aura/features/learning/presentation/cubit/learning_availability_cubit.dart';
import 'package:aura/features/learning/presentation/learning_navigation.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trails_home_section.dart';
import 'package:aura/features/learning/presentation/widgets/learning_focus_ring.dart';

/// Home: "continue estudando" quando o servidor devolve algo a retomar; sem
/// isso, uma linha discreta que leva às trilhas só se há trilha publicada.
/// Sem conteúdo, em falha ou offline sem cópia: não mostra nada.
class LearningHomeSection extends StatelessWidget {
  const LearningHomeSection({super.key});

  @override
  Widget build(BuildContext context) {
    // Sem o repositório (ex.: testes de Home isolada) a seção simplesmente some.
    if (!sl.isRegistered<LearningRepository>())
      return const SizedBox(height: AppSpacing.md);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ContinueLearningCubit(sl<LearningRepository>()),
        ),
        BlocProvider(
          create: (_) => LearningAvailabilityCubit(sl<LearningRepository>()),
        ),
      ],
      child: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  Future<void> _open(BuildContext context, Future<void> Function() go) async {
    final cubit = context.read<ContinueLearningCubit>();
    // Espera a tela fechar: o progresso muda lá dentro.
    await go();
    if (!cubit.isClosed) {
      await cubit.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    final t = LearningStrings(language);
    final colors = context.colors;
    final hasTracks = context.select(
      (LearningAvailabilityCubit c) => c.state?.hasTracks ?? false,
    );
    return BlocBuilder<ContinueLearningCubit, ContinueLearningState>(
      builder: (context, state) {
        final data = state is ContinueLearningLoaded ? state.data : null;
        if (state is ContinueLearningLoading)
          return const SizedBox(height: AppSpacing.md);
        if (data != null) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: TrailsHomeSection(
              language: language,
              data: data,
              onContinue: (d) => _open(
                context,
                () => d.kind == ContinueKind.sheet
                    ? LearningNavigation.openSheet(context, d.sheetSlug!)
                    : LearningNavigation.openTrail(context, d.trackSlug),
              ),
              onSeeAll: hasTracks
                  ? () => _open(
                      context,
                      () => LearningNavigation.openTrailsList(context),
                    )
                  : null,
            ),
          );
        }
        if (!hasTracks) return const SizedBox(height: AppSpacing.md);
        void explore() =>
            _open(context, () => LearningNavigation.openTrailsList(context));
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Semantics(
            button: true,
            label: '${t.exploreTrailsTitle}. ${t.exploreTrailsBody}',
            excludeSemantics: true,
            onTap: explore,
            child: LearningFocusRing(
              child: Material(
                color: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  side: BorderSide(color: colors.border),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: explore,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.route_outlined, color: colors.textSecondary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.exploreTrailsTitle,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: colors.textPrimary,
                                ),
                              ),
                              Text(
                                t.exploreTrailsBody,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: colors.textSecondary),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
