import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/core/router/app_route_observer.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:aura/features/catalog/l10n/catalog_strings.dart';
import 'package:aura/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:aura/features/catalog/presentation/cubit/catalog_state.dart';
import 'package:aura/features/catalog/presentation/mapped_activities.dart';
import 'package:aura/features/catalog/presentation/widgets/catalog_leaf_tile.dart';
import 'package:aura/features/catalog/presentation/widgets/catalog_node_tile.dart';
import 'package:aura/features/catalog/presentation/widgets/difficulty_selector.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart'
    show LearningAvailability;
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/presentation/cubit/learning_availability_cubit.dart';
import 'package:aura/features/learning/presentation/learning_navigation.dart';
import 'package:aura/features/learning/presentation/trails/pages/trails_pages.dart';
import 'package:aura/features/learning/presentation/widgets/subject_sections.dart';
import 'package:aura/features/progress/domain/repositories/progress_repository.dart';
import 'package:aura/features/questions/domain/entities/question_difficulty.dart';
import 'package:aura/features/questions/presentation/widgets/multiple_choice_view.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';

class CatalogListPage extends StatefulWidget {
  const CatalogListPage({
    required this.subject,
    required this.title,
    this.parentId,
    this.subtitle,
    this.difficulty,
    this.depth = 0,
    super.key,
  });

  final SubjectLike subject;
  final String title;
  final String? subtitle;
  final String? parentId;
  final QuestionDifficulty? difficulty;

  /// How many catalog levels below the subject root this screen's own list
  /// sits: 0 for the first screen after a subject (categories), 1+ for
  /// every screen reached from tapping into one of those (subtopics).
  /// Picks the tile -- [CatalogNodeTile] (with description) at 0,
  /// [CatalogLeafTile] (title only) below that.
  final int depth;

  @override
  State<CatalogListPage> createState() => _CatalogListPageState();
}

class _CatalogListPageState extends State<CatalogListPage> with RouteAware {
  SubjectSection _section = SubjectSection.questions;

  late final _cubit = CatalogCubit(
    sl<CatalogRepository>(),
    sl<ProgressRepository>(),
    subject: widget.subject.key,
    parentId: widget.parentId,
    difficulty: widget.difficulty,
    monitor: sl<ConnectionMonitor>(),
  );

  /// Só na raiz da matéria: decide quais abas existem.
  late final _availability =
      widget.parentId == null && sl.isRegistered<LearningRepository>()
      ? LearningAvailabilityCubit(sl<LearningRepository>())
      : null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<void>) appRouteObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    _cubit.close();
    _availability?.close();
    super.dispose();
  }

  // Called when a route pushed on top of this one (a finished activity, a
  // sub-topic list) is popped back to this one — refreshes the progress
  // bars without a CatalogLoading flash.
  @override
  void didPopNext() {
    _cubit.refresh();
    // Conteúdo pode ter sido publicado/despublicado enquanto estava fora.
    _availability?.load();
  }

  @override
  Widget build(BuildContext context) {
    final availability = _availability;
    if (availability == null) return _page(const [SubjectSection.questions]);
    return BlocBuilder<LearningAvailabilityCubit, LearningAvailability?>(
      bloc: availability,
      // Sem resposta nem cópia salva: reserva a barra e segura o conteúdo,
      // que só aparece já na posição final (sem salto quando as abas chegam
      // ou quando a matéria fica só com Questões).
      builder: (_, a) => a == null
          ? _page(SubjectSection.values, pending: true)
          : _page(subjectSectionsFor(a, widget.subject.key)),
    );
  }

  Widget _page(List<SubjectSection> sections, {bool pending = false}) {
    // A aba selecionada sumiu (servidor despublicou): volta para Questões.
    if (!sections.contains(_section)) _section = SubjectSection.questions;
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: Column(
          children: [
            ModernAppBar(
              title: widget.title,
              subtitle: widget.subtitle,
              showBackButton: true,
              trailing: widget.parentId == null
                  ? null
                  : TopicTheoryButton(
                      catalogNodeId: widget.parentId!,
                      subject: widget.subject.key,
                    ),
            ),
            if (widget.parentId == null)
              SubjectSectionTabs(
                selected: _section,
                sections: sections,
                placeholder: pending,
                accentColor: widget.subject.accentColor,
                onChanged: (s) => setState(() => _section = s),
              ),
            if (widget.parentId == null &&
                !pending &&
                _section == SubjectSection.questions)
              BlocBuilder<CatalogCubit, CatalogState>(
                builder: (context, _) => Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: DifficultySelector(
                    selected: context.read<CatalogCubit>().difficulty,
                    accentColor: widget.subject.accentColor,
                    onChanged: (value) =>
                        context.read<CatalogCubit>().setDifficulty(value),
                  ),
                ),
              ),
            Expanded(
              child: pending
                  ? const Center(child: AppAuraLoader.medium())
                  : widget.parentId == null &&
                        _section != SubjectSection.questions
                  ? (_section == SubjectSection.theory
                        ? SubjectTheoryTab(subject: widget.subject.key)
                        : TrailsTab(
                            subject: widget.subject.key,
                            onOpenTrail: LearningNavigation.openTrail,
                          ))
                  : BlocBuilder<CatalogCubit, CatalogState>(
                      builder: (context, state) => switch (state) {
                        CatalogLoading() => const Center(
                          child: AppAuraLoader.medium(),
                        ),
                        CatalogError(:final message, :final isConnection) =>
                          _ErrorView(
                            message: message,
                            isConnection: isConnection,
                          ),
                        CatalogLoaded(nodes: final nodes) when nodes.isEmpty =>
                          widget.parentId == null
                              ? (context.read<CatalogCubit>().difficulty == null
                                    ? const _ComingSoonView()
                                    : const _DifficultyEmptyView())
                              : MultipleChoiceView(
                                  catalogNodeId: widget.parentId!,
                                  difficulty: context
                                      .read<CatalogCubit>()
                                      .difficulty,
                                  onEmpty: (_) => const _ComingSoonView(),
                                ),
                        CatalogLoaded(
                          :final nodes,
                          :final progressByNodeId,
                          :final offlineMessage,
                        ) =>
                          ListView.separated(
                            padding: const EdgeInsets.all(24),
                            itemCount:
                                nodes.length + (offlineMessage == null ? 0 : 1),
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, rawIndex) {
                              if (offlineMessage != null && rawIndex == 0) {
                                return _SavedContentBanner(
                                  message: offlineMessage,
                                );
                              }
                              final index = offlineMessage == null
                                  ? rawIndex
                                  : rawIndex - 1;
                              final node = nodes[index];
                              final activityBuilder = mappedActivities[node.id];
                              void onTap() => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: activityBuilder != null
                                      ? (context) =>
                                            activityBuilder(context, node.id)
                                      : (_) => CatalogListPage(
                                          subject: widget.subject,
                                          title: node.title,
                                          subtitle: node.description,
                                          parentId: node.id,
                                          difficulty: context
                                              .read<CatalogCubit>()
                                              .difficulty,
                                          depth: widget.depth + 1,
                                        ),
                                ),
                              );
                              return widget.depth == 0
                                  ? CatalogNodeTile(
                                      node: node,
                                      subject: widget.subject,
                                      progress: progressByNodeId[node.id],
                                      onTap: onTap,
                                    )
                                  : CatalogLeafTile(
                                      node: node,
                                      subject: widget.subject,
                                      progress: progressByNodeId[node.id],
                                      onTap: onTap,
                                    );
                            },
                          ),
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComingSoonView extends StatelessWidget {
  const _ComingSoonView();

  @override
  Widget build(BuildContext context) {
    final t = CatalogStrings(context.watch<LocaleCubit>().state);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.construction_outlined,
              size: 40,
              color: context.colors.textSecondary,
            ),
            const SizedBox(height: 16),
            Text(
              t.comingSoonTitle,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t.comingSoonDescription,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _DifficultyEmptyView extends StatelessWidget {
  const _DifficultyEmptyView();

  @override
  Widget build(BuildContext context) {
    final t = CatalogStrings(context.watch<LocaleCubit>().state);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.filter_alt_off_outlined,
              size: 40,
              color: context.colors.textSecondary,
            ),
            const SizedBox(height: 16),
            Text(
              t.difficultyEmptyDescription,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedContentBanner extends StatelessWidget {
  const _SavedContentBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final t = CatalogStrings(context.watch<LocaleCubit>().state);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.colors.border),
      ),
      child: Row(
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 20,
            color: context.colors.textSecondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t.savedContentNotice,
              style: TextStyle(
                fontSize: 13,
                color: context.colors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => context.read<CatalogCubit>().load(),
            child: Text(t.retryButton),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.isConnection});

  final String message;
  final bool isConnection;

  @override
  Widget build(BuildContext context) {
    final t = CatalogStrings(context.watch<LocaleCubit>().state);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isConnection
                  ? Icons.wifi_off_rounded
                  : Icons.error_outline_rounded,
              size: 40,
              color: context.colors.error,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.colors.textSecondary),
            ),
            const SizedBox(height: 20),
            AppButton(
              label: t.retryButton,
              onPressed: () => context.read<CatalogCubit>().load(),
            ),
          ],
        ),
      ),
    );
  }
}
