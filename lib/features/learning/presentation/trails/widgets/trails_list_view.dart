import 'package:material_ui/material_ui.dart' hide StepState;
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/domain/subject_area.dart';
import 'package:aura/features/content_category/presentation/widgets/content_category_tab_bar.dart';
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
    this.category,
    this.onCategoryChanged,
    this.isLoading = false,
    this.hasError = false,
    this.isOffline = false,
    this.onRetry,
    this.selectedSlug,
  });

  final AppLanguage language;
  final List<LearningTrackSummary>? tracks;

  /// Tela geral: mostra o seletor de objetivo do Praticar no topo e agrupa as
  /// trilhas por área. Nulo na aba da matéria, que já é um recorte só.
  final ContentCategory? category;
  final ValueChanged<ContentCategory>? onCategoryChanged;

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
    final category = this.category;
    final tabs = category == null
        ? null
        : SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              AppSpacing.lg,
              AppSpacing.pageHorizontal,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: ContentCategoryTabBar(
                selected: category,
                language: language,
                onChanged: onCategoryChanged ?? (_) {},
              ),
            ),
          );
    final list0 = tracks ?? const <LearningTrackSummary>[];
    if (list0.isEmpty) {
      final notice = isLoading
          ? const Center(child: AppAuraLoader.medium())
          : hasError
          ? _Notice(
              icon: Icons.cloud_off_outlined,
              title: t.errorTitle,
              body: t.errorBody,
              action: onRetry == null
                  ? null
                  : AppButton(label: t.retry, onPressed: onRetry),
            )
          : _Notice(
              icon: Icons.route_outlined,
              title: t.emptyTitle,
              body: t.emptyBody,
            );
      return tabs == null
          ? notice
          : CustomScrollView(
              slivers: [
                tabs,
                SliverFillRemaining(child: notice),
              ],
            );
    }

    final running = list0.where((e) => e.inProgress).toList();
    final completed = list0.where((e) => e.completed).toList();
    final available = list0
        .where((e) => !e.inProgress && !e.completed)
        .toList();
    // Mesma margem do Início e do Praticar: a lista ocupa a largura toda e as
    // colunas evitam cartões esticados em telas largas.
    const pad = AppSpacing.pageHorizontal;
    Widget card(LearningTrackSummary track) => TrailCard(
      track: track,
      language: language,
      selected: track.slug == selectedSlug,
      onTap: () => onOpen(track),
    );

    Widget section(String title, List<LearningTrackSummary> items) {
      final rows = appColumnRows(context, items.map(card).toList());
      return SliverMainAxisGroup(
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
              itemCount: rows.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (_, i) => rows[i],
            ),
          ),
        ],
      );
    }

    return CustomScrollView(
      slivers: [
        ?tabs,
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
        if (category == null) ...[
          if (available.isNotEmpty) section(t.sectionAvailable, available),
        ] else
          for (final (title, items) in _byArea(category, available, t))
            section(title, items),
        if (completed.isNotEmpty) section(t.sectionCompleted, completed),
        SliverToBoxAdapter(
          child: SizedBox(height: AuraBottomNavBar.clearance(context)),
        ),
      ],
    );
  }

  /// Áreas do Praticar, na mesma ordem; trilha que passa por mais de uma área
  /// (ou por nenhuma conhecida) vai para "Várias áreas", no fim.
  List<(String, List<LearningTrackSummary>)> _byArea(
    ContentCategory category,
    List<LearningTrackSummary> items,
    TrailsStrings t,
  ) {
    final rest = [...items];
    final groups = <(String, List<LearningTrackSummary>)>[];
    for (final area in SubjectArea.of(category)) {
      final mine = [
        for (final track in rest)
          if (track.subjects.isNotEmpty &&
              track.subjects.every(
                (s) => SubjectArea.areaOf(category, s) == area,
              ))
            track,
      ];
      if (mine.isEmpty) continue;
      rest.removeWhere(mine.contains);
      groups.add((area.label(language), mine));
    }
    if (rest.isNotEmpty) groups.add((t.sectionSeveralAreas, rest));
    return groups;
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
