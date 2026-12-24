import 'package:material_ui/material_ui.dart' hide StepState;
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/l10n/trails_strings.dart';
import 'package:aura/features/learning/presentation/widgets/learning_focus_ring.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/aura_bottom_nav_bar.dart';
import 'package:aura/shared/widgets/content_width.dart';

/// Lista de trilhas: usada como aba "Trilhas" da matéria (o chamador já
/// filtra por matéria) e como tela geral. Sem estado próprio: dados + callbacks.
class TrailsListView extends StatelessWidget {
  const TrailsListView({
    required this.language,
    required this.onOpen,
    super.key,
    this.tracks,
    this.otherTracks = const [],
    this.isLoading = false,
    this.hasError = false,
    this.isOffline = false,
    this.onRetry,
    this.selectedSlug,
  });

  final AppLanguage language;
  final List<LearningTrackSummary>? tracks;

  /// Trilhas de outras categorias, num bloco à parte no fim da tela geral.
  final List<LearningTrackSummary> otherTracks;
  final bool isLoading;
  final bool hasError;

  /// Dados vindos do cache local (sem rede).
  final bool isOffline;
  final VoidCallback? onRetry;
  final ValueChanged<LearningTrackSummary> onOpen;

  /// Destaque da trilha aberta no modo lado a lado.
  final String? selectedSlug;

  @override
  Widget build(BuildContext context) {
    final t = TrailsStrings(language);
    final list = tracks;
    if ((list == null || list.isEmpty) && otherTracks.isEmpty) {
      if (isLoading) return const Center(child: AppAuraLoader.medium());
      if (hasError) {
        return _Notice(
          icon: Icons.cloud_off_outlined,
          title: t.errorTitle,
          body: t.errorBody,
          action: onRetry == null
              ? null
              : AppButton(label: t.retry, onPressed: onRetry),
        );
      }
      return _Notice(
        icon: Icons.route_outlined,
        title: t.emptyTitle,
        body: t.emptyBody,
      );
    }

    final list0 = list ?? const <LearningTrackSummary>[];
    final running = list0.where((e) => e.inProgress).toList();
    final completed = list0.where((e) => e.completed).toList();
    final available = list0
        .where((e) => !e.inProgress && !e.completed)
        .toList();
    // Mesma margem do Início e do Praticar: a lista ocupa a largura toda e as
    // colunas evitam cartões esticados em telas largas.
    const pad = AppSpacing.pageHorizontal;
    final columns = (MediaQuery.sizeOf(context).width / 480).floor().clamp(
      1,
      3,
    );

    Widget card(LearningTrackSummary track) => TrailCard(
      track: track,
      language: language,
      selected: track.slug == selectedSlug,
      onTap: () => onOpen(track),
    );

    Widget section(String title, List<LearningTrackSummary> items) =>
        SliverMainAxisGroup(
          slivers: [
            SliverToBoxAdapter(
              child: Semantics(
                header: true,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    pad,
                    AppSpacing.xl,
                    pad,
                    AppSpacing.sm,
                  ),
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: context.colors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: pad),
              sliver: SliverList.separated(
                itemCount: (items.length / columns).ceil(),
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (_, row) {
                  if (columns == 1) return card(items[row]);
                  final first = row * columns;
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.md,
                      children: [
                        for (var i = first; i < first + columns; i++)
                          Expanded(
                            child: i < items.length
                                ? card(items[i])
                                : const SizedBox.shrink(),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );

    return CustomScrollView(
      slivers: [
        if (isOffline)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(pad, AppSpacing.md, pad, 0),
              child: Row(
                children: [
                  Icon(
                    Icons.cloud_off_outlined,
                    size: 18,
                    color: context.colors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      t.offlineBanner,
                      style: TextStyle(color: context.colors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (running.isNotEmpty) section(t.sectionInProgress, running),
        if (available.isNotEmpty) section(t.sectionAvailable, available),
        if (completed.isNotEmpty) section(t.sectionCompleted, completed),
        if (otherTracks.isNotEmpty)
          section(
            list0.isEmpty ? t.sectionAvailable : t.sectionOtherCategories,
            otherTracks,
          ),
        SliverToBoxAdapter(
          child: SizedBox(height: AuraBottomNavBar.clearance(context)),
        ),
      ],
    );
  }
}

class TrailCard extends StatelessWidget {
  const TrailCard({
    required this.track,
    required this.language,
    required this.onTap,
    super.key,
    this.selected = false,
  });

  final LearningTrackSummary track;
  final AppLanguage language;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = TrailsStrings(language);
    final colors = context.colors;
    final meta = <String>[
      if (track.category != null) t.categoryLabel(track.category!),
      t.stepCount(track.stepCount),
      if (track.estimatedMinutes != null && track.estimatedMinutes! > 0)
        t.minutes(track.estimatedMinutes!),
    ].join(' · ');
    final subjects = track.subjects
        .map((k) => subjectFromKey(k).label(language))
        .join(', ');
    final started = track.enrolled || track.completedSteps > 0;
    final progressText = [
      t.progressOf(track.completedSteps, track.stepCount),
      if (track.completed) t.stateLabel(StepState.completed),
      if (track.pendingNewSteps > 0) t.newSteps(track.pendingNewSteps),
    ].join(' · ');

    return Semantics(
      button: true,
      selected: selected,
      label: [
        track.title,
        meta,
        if (subjects.isNotEmpty) subjects,
        if (started) progressText,
      ].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: LearningFocusRing(
        child: Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(
              color: selected ? colors.primary : colors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  if (track.description != null &&
                      track.description!.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      track.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: colors.textSecondary),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Text(meta, style: TextStyle(color: colors.textSecondary)),
                  if (subjects.isNotEmpty)
                    Text(
                      subjects,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: colors.textSecondary),
                    ),
                  if (started) ...[
                    const SizedBox(height: AppSpacing.md),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: LinearProgressIndicator(
                        value: track.progress,
                        minHeight: 6,
                        backgroundColor: colors.border,
                        color: track.completed && track.pendingNewSteps == 0
                            ? colors.success
                            : colors.primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      progressText,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: appHorizontalPadding(context),
          vertical: AppSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: colors.textSecondary),
            const SizedBox(height: AppSpacing.md),
            Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textSecondary),
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.xl),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
