import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/router/app_router.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/error_review/presentation/pages/error_review_list_page.dart';
import 'package:aura/features/favorites/presentation/pages/favorites_list_page.dart';
import 'package:aura/features/flashcards/presentation/flashcard_navigation.dart';
import 'package:aura/features/home/presentation/cubit/home_summary_cubit.dart';
import 'package:aura/features/home/presentation/cubit/home_summary_state.dart';
import 'package:aura/features/mock_exam/domain/entities/active_mock_exam.dart';
import 'package:aura/features/mock_exam/domain/mock_exam_failure.dart';
import 'package:aura/features/mock_exam/domain/repositories/mock_exam_repository.dart';
import 'package:aura/features/mock_exam/l10n/mock_exam_strings.dart';
import 'package:aura/features/mock_exam/presentation/pages/mock_exam_session_page.dart';
import 'package:aura/features/mock_exam/presentation/pages/mock_exam_setup_page.dart';
import 'package:aura/features/mock_exam/presentation/widgets/mock_exam_active_sheet.dart';
import 'package:aura/features/practice/domain/entities/practice_option.dart';
import 'package:aura/features/practice/presentation/pages/quick_practice_page.dart';
import 'package:aura/features/flashcards/data/flashcard_runtime.dart';
import 'package:aura/features/practice/l10n/practice_home_strings.dart';
import 'package:aura/features/practice/presentation/cubit/flashcard_home_cubit.dart';
import 'package:aura/features/practice/presentation/widgets/practice_cards.dart';

/// The ways into practice that don't start from a subject, on Home: a quick
/// mixed deck (the hero), pending mistakes and flashcards (the two banners),
/// a mock exam, and the saved questions (the quietest). Positions never
/// change; only the subtle highlight follows the student's context.
class PracticeOptionsList extends StatelessWidget {
  const PracticeOptionsList({super.key});

  void _push(BuildContext context, Widget page) {
    if (openPaywallIfBlocked(context)) return;
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _open(
    BuildContext context,
    PracticeOption option,
    ActiveMockExam? activeMockExam,
  ) {
    if (option == PracticeOption.flashcards) {
      final cards = sl.isRegistered<FlashcardRuntime>()
          ? context.read<FlashcardHomeCubit>()
          : null;
      unawaited(
        FlashcardNavigation.openHub(context).then((_) => cards?.load()),
      );
      return;
    }
    final page = switch (option) {
      PracticeOption.quickPractice => const QuickPracticePage(),
      PracticeOption.reviewMistakes => const ErrorReviewListPage(),
      PracticeOption.flashcards => throw StateError('handled above'),
      PracticeOption.favorites => const FavoritesListPage(),
      // With one in progress the card reads "Continuar simulado" and goes
      // straight back into it; otherwise it opens the setup screen.
      PracticeOption.mockExam =>
        activeMockExam == null
            ? const MockExamSetupPage()
            : MockExamSessionPage(mockExamId: activeMockExam.id),
    };
    _push(context, page);
  }

  /// "Montar outro" while one is in progress: never discards on its own --
  /// the user picks continue or discard in the sheet first.
  Future<void> _buildAnother(
    BuildContext context,
    ActiveMockExam active,
    AppLanguage language,
  ) async {
    final choice = await showMockExamActiveSheet(
      context,
      active: active,
      language: language,
      onDiscard: (id) async {
        final result = await sl<MockExamRepository>().abandonMockExam(id);
        return switch (result) {
          Success() => null,
          Error(:final failure) =>
            failure is MockExamFailure
                ? failure
                : MockExamFailure(MockExamFailureKind.unexpected),
        };
      },
    );
    if (!context.mounted) return;
    switch (choice) {
      case MockExamActiveChoice.continueExam:
        _push(context, MockExamSessionPage(mockExamId: active.id));
      case MockExamActiveChoice.discarded:
        // Refresh right away so the card is back to "Montar simulado" even
        // before the setup screen is popped.
        unawaited(context.read<HomeSummaryCubit>().refresh());
        _push(context, const MockExamSetupPage());
      case null:
        break;
    }
  }

  PracticeFocus _focus(int? pendingErrors, FlashcardHomeState cards) {
    if ((pendingErrors ?? 0) > 0) return PracticeFocus.errors;
    if (cards is FlashcardHomeLoaded && cards.due > 0) {
      return PracticeFocus.flashcards;
    }
    return PracticeFocus.quick;
  }

  @override
  Widget build(BuildContext context) {
    // Sem o runtime (ex.: testes de Home isolada) o banner mostra só o texto fixo.
    if (!sl.isRegistered<FlashcardRuntime>()) {
      return _Body(this, hasCards: false);
    }
    return BlocProvider(
      create: (_) => FlashcardHomeCubit(sl<FlashcardRuntime>())..load(),
      child: _Body(this, hasCards: true),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.list, {required this.hasCards});
  final PracticeOptionsList list;
  final bool hasCards;

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    final home = PracticeHomeStrings(language);
    final mockExamStrings = MockExamStrings(language);
    final summaryState = context.watch<HomeSummaryCubit>().state;
    final loaded = summaryState is HomeSummaryLoaded ? summaryState : null;
    final activeMockExam = loaded?.activeMockExam;
    final FlashcardHomeState cards = hasCards
        ? context.watch<FlashcardHomeCubit>().state
        : const FlashcardHomeUnknown();
    final pending = loaded?.pendingErrorsCount;
    final focus = list._focus(pending, cards);

    final String? cardStatus = switch (cards) {
      FlashcardHomeLoaded(:final published, :final due) =>
        published == 0
            ? home.flashcardsSoon
            : due > 0
            ? home.flashcardsDue(due)
            : home.flashcardsUpToDate,
      _ => null,
    };

    final errors = ErrorsBanner(
      title: PracticeOption.reviewMistakes.title(language),
      tagline: home.errorsTagline,
      count: pending,
      unit: pending == null ? null : home.errorsUnit(pending),
      allClearTitle: home.errorsAllClear,
      allClearBody: home.errorsAllClearBody,
      focused: focus == PracticeFocus.errors,
      onTap: () =>
          list._open(context, PracticeOption.reviewMistakes, activeMockExam),
    );
    final flashcards = FlashcardsBanner(
      title: PracticeOption.flashcards.title(language),
      tagline: home.flashcardsTagline,
      loading: cards is FlashcardHomeLoading,
      status: cardStatus,
      highlight: cards is FlashcardHomeLoaded && cards.due > 0,
      focused: focus == PracticeFocus.flashcards,
      onTap: () =>
          list._open(context, PracticeOption.flashcards, activeMockExam),
    );
    final wide = MediaQuery.sizeOf(context).width >= 720;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PracticeHeroCard(
          title: PracticeOption.quickPractice.title(language),
          body: home.quickBody,
          cta: home.quickCta,
          onTap: () =>
              list._open(context, PracticeOption.quickPractice, activeMockExam),
        ),
        const SizedBox(height: 14),
        if (wide)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: errors),
                const SizedBox(width: 14),
                Expanded(child: flashcards),
              ],
            ),
          )
        else ...[
          errors,
          const SizedBox(height: 14),
          flashcards,
        ],
        const SizedBox(height: 14),
        MockExamCard(
          title: activeMockExam != null
              ? mockExamStrings.continueTitle
              : PracticeOption.mockExam.title(language),
          subtitle: switch (activeMockExam) {
            final active? => mockExamStrings.answeredProgress(
              active.answeredCount,
              active.questionCount,
            ),
            null => PracticeOption.mockExam.description(language),
          },
          onTap: () =>
              list._open(context, PracticeOption.mockExam, activeMockExam),
        ),
        if (activeMockExam != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () =>
                  list._buildAnother(context, activeMockExam, language),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(mockExamStrings.buildAnotherButton),
            ),
          ),
        const SizedBox(height: 10),
        FavoritesCard(
          title: home.favoritesTitle,
          subtitle: loaded?.favoritesCount == null
              ? home.favoritesBody
              : home.favoritesCount(loaded!.favoritesCount!),
          onTap: () =>
              list._open(context, PracticeOption.favorites, activeMockExam),
        ),
      ],
    );
  }
}
