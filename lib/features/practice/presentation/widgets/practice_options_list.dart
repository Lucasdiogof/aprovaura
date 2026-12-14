import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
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
    // Enquanto os números reais não chegam, nada de herói provisório: um
    // esqueleto do mesmo tamanho evita o "pisca" de um card para outro.
    final waiting =
        summaryState is HomeSummaryLoading ||
        (hasCards && cards is FlashcardHomeLoading);

    VoidCallback go(PracticeOption o) =>
        () => list._open(context, o, activeMockExam);

    final hero = switch (focus) {
      PracticeFocus.errors => PracticeHero(
        icon: Icons.published_with_changes_rounded,
        eyebrow: PracticeOption.reviewMistakes.title(language),
        value: pending,
        unit: home.errorsUnit(pending ?? 0),
        body: home.errorsTagline,
        cta: home.reviewNow,
        onTap: go(PracticeOption.reviewMistakes),
      ),
      PracticeFocus.flashcards => PracticeHero(
        icon: Icons.style_rounded,
        eyebrow: PracticeOption.flashcards.title(language),
        value: cards is FlashcardHomeLoaded ? cards.due : 0,
        unit: home.flashcardsUnit(cards is FlashcardHomeLoaded ? cards.due : 0),
        body: home.flashcardsTagline,
        cta: home.reviewNow,
        onTap: go(PracticeOption.flashcards),
      ),
      PracticeFocus.quick => PracticeHero(
        icon: Icons.bolt_rounded,
        eyebrow: PracticeOption.quickPractice.title(language),
        title: home.quickTitle,
        body: home.quickBody,
        cta: home.quickCta,
        onTap: go(PracticeOption.quickPractice),
      ),
    };

    final tiles = <PracticeFocus, Widget>{
      PracticeFocus.quick: PracticeTile(
        icon: Icons.bolt_rounded,
        title: PracticeOption.quickPractice.title(language),
        subtitle: home.quickShort,
        onTap: go(PracticeOption.quickPractice),
      ),
      PracticeFocus.errors: PracticeTile(
        icon: Icons.published_with_changes_rounded,
        title: PracticeOption.reviewMistakes.title(language),
        subtitle: switch (pending) {
          null => home.errorsTagline,
          0 => home.errorsAllClear,
          final n => home.errorsShort(n),
        },
        onTap: go(PracticeOption.reviewMistakes),
      ),
      PracticeFocus.flashcards: PracticeTile(
        icon: Icons.style_rounded,
        title: PracticeOption.flashcards.title(language),
        subtitle: switch (cards) {
          FlashcardHomeLoaded(published: > 0, :final due) =>
            due > 0 ? home.flashcardsDueShort(due) : home.flashcardsUpToDate,
          _ => home.flashcardsSpaced,
        },
        onTap: go(PracticeOption.flashcards),
      ),
    };
    final secondary = [
      for (final f in PracticeFocus.values)
        if (f != focus && !(f == PracticeFocus.errors && pending == 0))
          tiles[f]!,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (waiting)
          const _Shimmer(
            child: Column(
              children: [
                _Skeleton(height: 168, radius: 20),
                SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _Skeleton(height: 150, radius: 20)),
                    SizedBox(width: 12),
                    Expanded(child: _Skeleton(height: 150, radius: 20)),
                  ],
                ),
              ],
            ),
          )
        else ...[
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: KeyedSubtree(key: ValueKey(focus), child: hero),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < secondary.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: secondary[i]),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        PracticeRow(
          icon: Icons.fact_check_outlined,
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
          onTap: go(PracticeOption.mockExam),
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
        const SizedBox(height: 12),
        FavoritesRow(
          title: home.favoritesTitle,
          subtitle: loaded?.favoritesCount == null
              ? home.favoritesBody
              : home.favoritesCount(loaded!.favoritesCount!),
          onTap: go(PracticeOption.favorites),
        ),
      ],
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.height, required this.radius});
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: c.border),
      ),
    );
  }
}

/// Brilho que corre sobre os esqueletos, um só para o bloco inteiro.
/// Parado com "reduzir movimento".
class _Shimmer extends StatefulWidget {
  const _Shimmer({required this.child});
  final Widget child;

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    final base = context.colors.textPrimary;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (rect) => LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            base.withValues(alpha: 0),
            base.withValues(alpha: .10),
            base.withValues(alpha: 0),
          ],
          stops: const [0.35, 0.5, 0.65],
          transform: _Slide(_c.value),
        ).createShader(rect),
        child: child,
      ),
    );
  }
}

class _Slide extends GradientTransform {
  const _Slide(this.t);
  final double t;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (t * 2 - 1), 0, 0);
}
