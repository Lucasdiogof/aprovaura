import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' hide StepState;
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/router/app_router.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/error_review/presentation/pages/error_review_list_page.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_repository.dart';
import 'package:aura/features/flashcards/presentation/flashcard_navigation.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/l10n/learning_strings.dart';
import 'package:aura/features/learning/presentation/cubit/theory_reader_cubit.dart';
import 'package:aura/features/learning/presentation/theory/pages/theory_reader_page.dart';
import 'package:aura/features/learning/presentation/trails/pages/trails_pages.dart';
import 'package:aura/features/questions/presentation/widgets/multiple_choice_view.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';

/// Ligações entre Teoria, Trilhas e a sessão de questões existente. Usam as
/// mesmas rotas por `Navigator.push` do resto do estudo.
class LearningNavigation {
  const LearningNavigation._();

  /// Abre uma ficha. [replace] troca a rota atual (anterior/próxima) em vez
  /// de empilhar.
  static Future<void> openSheet(
    BuildContext context,
    String slug, {
    bool replace = false,
  }) {
    if (openPaywallIfBlocked(context)) return Future<void>.value();
    final route = MaterialPageRoute<void>(
      settings: RouteSettings(name: 'theory/$slug'),
      builder: (_) => BlocProvider(
        create: (_) => TheoryReaderCubit(sl<LearningRepository>(), slug: slug),
        child: Builder(
          builder: (ctx) => TheoryReaderPage(
            onOpenSheet: (next) => openSheet(ctx, next, replace: true),
            onPractice: (nodeId) => openPractice(ctx, [nodeId]),
            memorizeAvailable: FlashcardNavigation.nodeHasCards,
            onMemorize: (nodeId, title) => unawaited(
              FlashcardNavigation.openSession(
                ctx,
                FlashcardScope(nodeId: nodeId),
                title: title,
              ),
            ),
          ),
        ),
      ),
    );
    final nav = Navigator.of(context);
    return replace ? nav.pushReplacement<void, void>(route) : nav.push(route);
  }

  /// Sessão de questões do(s) tópico(s). Com vários tópicos e uma etapa
  /// ([stepId]) o servidor escolhe o próximo (menor proporção respondida, de
  /// modo que todos sejam cobertos); sem resposta (offline, servidor antigo,
  /// tudo respondido) abre o primeiro, de forma previsível.
  static Future<void> openPractice(
    BuildContext context,
    List<String> nodeIds, {
    String? title,
    String? stepId,
  }) async {
    if (nodeIds.isEmpty || openPaywallIfBlocked(context)) return;
    var node = nodeIds.first;
    if (nodeIds.length > 1 && stepId != null) {
      final picked = await sl<LearningRepository>().nextPracticeNode(
        stepId,
        nodeIds,
      );
      if (!context.mounted) return;
      final id = picked is Success<String?> ? picked.data : null;
      if (id != null && nodeIds.contains(id)) node = id;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: 'practice/$node'),
        builder: (_) => _PracticePage(nodeId: node, title: title),
      ),
    );
  }

  static Future<void> openTrail(BuildContext context, String slug) {
    if (openPaywallIfBlocked(context)) return Future<void>.value();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: 'trail/$slug'),
        builder: (_) => TrailDetailPage(
          slug: slug,
          onOpenSheet: (ctx, s) => openSheet(ctx, s),
          onPractice: (ctx, nodes, stepId) =>
              openPractice(ctx, nodes, stepId: stepId),
          onOpenResource: (ctx, step) {
            if (step.kind == StepKind.errorReview) {
              return Navigator.of(ctx).push(
                MaterialPageRoute<void>(
                  settings: const RouteSettings(name: 'error-review'),
                  builder: (_) => const ErrorReviewListPage(),
                ),
              );
            } else if (step.nodeIds.isEmpty) {
              return FlashcardNavigation.openHub(ctx);
            } else {
              return FlashcardNavigation.openStepSession(
                ctx,
                step.id,
                step.nodeIds,
                title: step.title,
              );
            }
          },
          onStudyStatus: (step) async {
            final r = await sl<FlashcardRepository>().studyStepStatus(step.id);
            return r is Success<Map<String, dynamic>> ? r.data : null;
          },
        ),
      ),
    );
  }

  static Future<void> openTrailsList(BuildContext context) {
    if (openPaywallIfBlocked(context)) return Future<void>.value();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'trails'),
        builder: (_) => const TrailsListPage(onOpenTrail: openTrail),
      ),
    );
  }
}

class _PracticePage extends StatelessWidget {
  const _PracticePage({required this.nodeId, this.title});

  final String nodeId;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final t = LearningStrings(context.watch<LocaleCubit>().state);
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Column(
        children: [
          ModernAppBar(
            title: title ?? t.tabQuestions,
            showBackButton: true,
            compact: true,
          ),
          Expanded(
            child: MultipleChoiceView(
              catalogNodeId: nodeId,
              onEmpty: (_) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    t.practiceEmpty,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.colors.textSecondary),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
