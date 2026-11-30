import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/atualidades/presentation/pages/atualidades_areas_page.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/features/catalog/presentation/pages/catalog_list_page.dart';
import 'package:aura/features/content_category/data/subject_catalog_repository.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/presentation/cubit/content_category_cubit.dart';
import 'package:aura/features/content_category/presentation/widgets/content_category_tab_bar.dart';
import 'package:aura/features/essay/presentation/pages/essay_themes_page.dart';
import 'package:aura/features/home/l10n/home_strings.dart';
import 'package:aura/features/practice/l10n/practice_strings.dart';
import 'package:aura/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/features/subjects/presentation/widgets/subject_card.dart';

/// The catalog, one card per subject. Practising a specific subject means
/// starting here; the shortcuts that pick questions across subjects live on
/// Home.
class PracticePage extends StatefulWidget {
  const PracticePage({super.key});

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> {
  // The "matérias em foco" seen on the previous build, so a subject that
  // just switched from out-of-focus to in-focus (the person just picked it
  // on the settings screen and came back) can play its sparkle once. Null
  // until the first real profile is seen, so opening the tab with an
  // already-focused subject never animates.
  Set<Subject>? _previousFocus;
  Set<Subject> _justEntered = const {};

  // Subjects of the selected objective (null while loading). Reloaded on
  // every tab switch; a late answer for a tab no longer selected is dropped.
  final _categoryCubit = sl<ContentCategoryCubit>();
  StreamSubscription<ContentCategory>? _categorySub;
  List<String>? _subjectKeys;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _categoryCubit.reload();
    _categorySub = _categoryCubit.stream.listen(_loadSubjects);
    _loadSubjects(_categoryCubit.state);
  }

  @override
  void dispose() {
    _categorySub?.cancel();
    super.dispose();
  }

  Future<void> _loadSubjects(ContentCategory category) async {
    final id = ++_requestId;
    if (_subjectKeys != null) setState(() => _subjectKeys = null);
    final keys = await sl<SubjectCatalogRepository>().subjectKeys(category);
    if (!mounted || id != _requestId) return;
    setState(() => _subjectKeys = keys);
  }

  void _syncFocus(Set<Subject> current) {
    final previous = _previousFocus;
    // Idempotent on purpose: a rebuild for an unrelated reason (locale,
    // theme, anything else this page watches) must not recompute the diff
    // against a focus set that hasn't actually changed -- that would wipe
    // "just entered" before the sparkle has had a chance to show at all.
    if (previous != null && setEquals(previous, current)) return;
    _justEntered = previous == null ? const {} : current.difference(previous);
    _previousFocus = current;
  }

  /// Focused subjects first, in the order they were favorited (the order
  /// `interestedSubjects` was saved in), then the rest as [keys] came (known
  /// subjects in `Subject.values` order, then catalog-only ones). Picking a
  /// subject as "em foco" is a real reason to see it without scrolling, and
  /// the person's own order is what decides it. Only subjects the selected
  /// objective offers are shown.
  String? _caption(String key, AppLanguage language) {
    if (key == 'redacao') return null;
    final n = sl<SubjectCatalogRepository>().countOf(_categoryCubit.state, key);
    if (n == null || n == 0) return null;
    final word = switch (language) {
      AppLanguage.portuguese => 'questões',
      AppLanguage.english => 'questions',
      AppLanguage.spanish => 'preguntas',
    };
    return '$n $word';
  }

  List<SubjectLike> _orderedSubjects(
    List<Subject> focusOrder,
    List<String> keys,
  ) {
    final available = keys.toSet();
    final ordered = <SubjectLike>[];
    final seen = <String>{};
    for (final subject in focusOrder) {
      if (available.contains(subject.key) && seen.add(subject.key)) {
        ordered.add(subject);
      }
    }
    for (final key in keys) {
      if (seen.add(key)) ordered.add(subjectFromKey(key));
    }
    return ordered;
  }

  void _openSubject(
    BuildContext context,
    SubjectLike subject,
    AppLanguage language,
  ) {
    if (subject.key == Subject.atualidades.key) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AtualidadesAreasPage()),
      );
      return;
    }
    if (subject.key == Subject.redacao.key) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const EssayThemesPage()));
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            CatalogListPage(subject: subject, title: subject.label(language)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    final t = PracticeStrings(language);
    final homeStrings = HomeStrings(language);
    final focusOrder = context
        .watch<ProfileCubit>()
        .state
        .profile
        ?.interestedSubjects;
    final focus = focusOrder?.toSet();
    if (focus != null) _syncFocus(focus);
    final keys = _subjectKeys;
    final orderedSubjects = keys == null
        ? const <SubjectLike>[]
        : _orderedSubjects(focusOrder ?? const [], keys);
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            // Mesma margem lateral do Início e do Perfil: a tela ocupa a largura toda.
            const side = AppSpacing.pageHorizontal;
            final textScale = MediaQuery.textScalerOf(context).scale(1);
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(side, 24, side, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.pageTitle,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: context.colors.textPrimary,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          homeStrings.chooseSubjectHeading,
                          style: TextStyle(color: context.colors.textSecondary),
                        ),
                        const SizedBox(height: 16),
                        BlocBuilder<ContentCategoryCubit, ContentCategory>(
                          bloc: _categoryCubit,
                          builder: (context, category) => ContentCategoryTabBar(
                            selected: category,
                            language: language,
                            onChanged: _categoryCubit.select,
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
                if (keys == null)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: AppAuraLoader.medium()),
                  )
                else if (orderedSubjects.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          t.categoryComingSoon,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: context.colors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(side, 0, side, 24),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                        // Large system fonts: one column, and a card tall enough
                        // for the scaled text (the fixed part is icon + padding;
                        // the scaled part is worst case: 2 label lines + 4 description lines).
                        maxCrossAxisExtent: textScale > 1.15 ? 600 : 280,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: 90 + 104 * textScale,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        // Redação is one of the subjects (last unless picked as
                        // "em foco"); tapping it opens the essay screen.
                        (context, index) {
                          final subject = orderedSubjects[index];
                          return SubjectCard(
                            key: ValueKey(subject.key),
                            subject: subject,
                            language: language,
                            glow: true,
                            caption: _caption(subject.key, language),
                            inFocus:
                                subject is Subject &&
                                (focus?.contains(subject) ?? false),
                            justEnteredFocus:
                                subject is Subject &&
                                _justEntered.contains(subject),
                            onTap: () =>
                                _openSubject(context, subject, language),
                          );
                        },
                        childCount: orderedSubjects.length,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
