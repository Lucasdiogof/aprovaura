import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' hide StepState;
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/presentation/cubit/content_category_cubit.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/l10n/trails_strings.dart';
import 'package:aura/features/learning/presentation/cubit/track_detail_cubit.dart';
import 'package:aura/features/learning/presentation/cubit/track_list_cubit.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trail_detail_view.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trail_step_sheet.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trails_list_view.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';

/// Lista de trilhas sem moldura: serve de aba "Trilhas" da matéria
/// ([subject] preenchido) ou de corpo da tela geral.
class TrailsTab extends StatelessWidget {
  const TrailsTab({this.subject, this.onOpenTrail, super.key});

  final String? subject;

  /// Abre o detalhe com as ações integradas (ficha, prática, cartões); sem isto
  /// o detalhe abriria sem ações.
  final OpenTrail? onOpenTrail;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TrackListCubit(
        sl<LearningRepository>(),
        subject: subject,
        monitor: sl<ConnectionMonitor>(),
      ),
      child: _TrailsTabBody(
        onOpenTrail: onOpenTrail,
        categoryCubit: subject == null ? sl<ContentCategoryCubit>() : null,
      ),
    );
  }
}

class _TrailsTabBody extends StatelessWidget {
  const _TrailsTabBody({this.onOpenTrail, this.categoryCubit});

  final OpenTrail? onOpenTrail;

  /// O mesmo objetivo do Praticar: trocar em uma tela vale na outra.
  final ContentCategoryCubit? categoryCubit;

  @override
  Widget build(BuildContext context) {
    final categories = categoryCubit;
    if (categories == null) return _list(context, null);
    return BlocConsumer<ContentCategoryCubit, ContentCategory>(
      bloc: categories,
      listener: (context, _) => context.read<TrackListCubit>().load(),
      builder: _list,
    );
  }

  Widget _list(BuildContext context, ContentCategory? category) {
    final language = context.watch<LocaleCubit>().state;
    final cubit = context.read<TrackListCubit>();
    return BlocBuilder<TrackListCubit, TrackListState>(
      builder: (context, state) => TrailsListView(
        language: language,
        isLoading: state is TrackListLoading,
        hasError: state is TrackListError,
        isOffline: state is TrackListLoaded && state.offlineReason != null,
        tracks: state is TrackListLoaded ? state.tracks : null,
        category: category,
        onCategoryChanged: categoryCubit?.select,
        onRetry: cubit.load,
        onOpen: (t) async {
          await (onOpenTrail?.call(context, t.slug) ??
              Navigator.of(context).push<void>(
                MaterialPageRoute(
                  settings: RouteSettings(name: 'trail/${t.slug}'),
                  builder: (_) => TrailDetailPage(slug: t.slug),
                ),
              ));
          if (!cubit.isClosed) await cubit.refresh();
        },
      ),
    );
  }
}

/// Tela geral de trilhas (todas as matérias), aberta pela Home.
class TrailsListPage extends StatelessWidget {
  const TrailsListPage({
    this.onOpenTrail,
    this.showBackButton = true,
    super.key,
  });

  final OpenTrail? onOpenTrail;

  /// False when this is a bottom-nav tab instead of a pushed screen.
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final t = TrailsStrings(context.watch<LocaleCubit>().state);
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Column(
        children: [
          ModernAppBar(title: t.listTitle, showBackButton: showBackButton),
          Expanded(child: TrailsTab(onOpenTrail: onOpenTrail)),
        ],
      ),
    );
  }
}

typedef OpenTrail = Future<void> Function(BuildContext context, String slug);
typedef OpenSheet = FutureOr<void> Function(BuildContext context, String slug);
typedef StudyStatus = Future<Map<String, dynamic>?> Function(TrackStep step);
typedef OpenResource =
    Future<void> Function(BuildContext context, TrackStep step);
typedef StartPractice =
    FutureOr<void> Function(
      BuildContext context,
      List<String> nodeIds,
      String stepId,
    );

/// Detalhe de uma trilha. Abrir ficha e iniciar prática ficam por conta de
/// quem integra (leitor de teoria e sessão de questões).
class TrailDetailPage extends StatelessWidget {
  const TrailDetailPage({
    required this.slug,
    super.key,
    this.onOpenSheet,
    this.onPractice,
    this.onOpenResource,
    this.onStudyStatus,
  });

  final String slug;
  final OpenSheet? onOpenSheet;
  final StartPractice? onPractice;
  final OpenResource? onOpenResource;
  final StudyStatus? onStudyStatus;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TrackDetailCubit(sl<LearningRepository>(), slug: slug),
      child: _DetailBody(
        onOpenSheet: onOpenSheet,
        onPractice: onPractice,
        onOpenResource: onOpenResource,
        onStudyStatus: onStudyStatus,
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({
    this.onOpenSheet,
    this.onPractice,
    this.onOpenResource,
    this.onStudyStatus,
  });

  final OpenSheet? onOpenSheet;
  final StartPractice? onPractice;
  final OpenResource? onOpenResource;
  final StudyStatus? onStudyStatus;

  void _openStep(BuildContext context, TrackStep step) {
    final cubit = context.read<TrackDetailCubit>();
    final language = context.read<LocaleCubit>().state;
    showTrailStepSheet(
      context,
      step: step,
      language: language,
      onOpenSheet: (s) => onOpenSheet?.call(context, s),
      onPractice: (nodes, id) => onPractice?.call(context, nodes, id),
      onRefresh: (id) async {
        await cubit.refresh();
        final s = cubit.state;
        if (s is! TrackDetailLoaded) return null;
        for (final x in s.detail.steps) {
          if (x.id == id) return x;
        }
        return null;
      },
      onOpenResource: onOpenResource == null
          ? null
          : (step) => onOpenResource!(context, step),
      onStudyStatus: onStudyStatus,
      nextStep: () {
        final s = cubit.state;
        return s is TrackDetailLoaded ? s.detail.nextStep : null;
      },
      onOpenNext: (next) => _openStep(context, next),
      failureText: () {
        final s = cubit.state;
        return s is TrackDetailLoaded && s.ruleError != null
            ? TrailsStrings(language).ruleError(s.ruleError!)
            : null;
      },
      onRecord: (id, event) async {
        await cubit.recordProgress(id, event);
        final s = cubit.state;
        if (s is! TrackDetailLoaded ||
            s.actionError != null ||
            s.ruleError != null) {
          return null;
        }
        for (final x in s.detail.steps) {
          if (x.id == id) return x;
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    final t = TrailsStrings(language);
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Column(
        children: [
          ModernAppBar(title: t.listTitle, showBackButton: true),
          Expanded(
            child: BlocBuilder<TrackDetailCubit, TrackDetailState>(
              builder: (context, state) => switch (state) {
                TrackDetailLoading() => const Center(
                  child: AppAuraLoader.medium(),
                ),
                TrackDetailError() => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(t.errorTitle, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        AppButton(
                          label: t.retry,
                          onPressed: context.read<TrackDetailCubit>().load,
                        ),
                      ],
                    ),
                  ),
                ),
                TrackDetailLoaded() => TrailDetailView(
                  detail: state.detail,
                  language: language,
                  busy: state.busy,
                  onPrimary: () {
                    final cubit = context.read<TrackDetailCubit>();
                    final d = state.detail;
                    if (!d.summary.enrolled && d.summary.completedSteps == 0) {
                      cubit.start();
                    }
                    final next = d.nextStep;
                    if (next != null) _openStep(context, next);
                  },
                  onStepTap: (s) => _openStep(context, s),
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}
