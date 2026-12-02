import 'package:aura/core/router/app_router.dart';
import 'dart:async';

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

  void _openSubject(
    BuildContext context,
    SubjectLike subject,
    AppLanguage language,
  ) {
    if (openPaywallIfBlocked(context)) return;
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
    final keys = _subjectKeys;
    final orderedSubjects = keys == null
        ? const <SubjectLike>[]
        : [for (final key in keys) subjectFromKey(key)];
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
                        mainAxisExtent: 100 + 104 * textScale,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        // Redação is one of the subjects (always last); tapping
                        // it opens the essay screen.
                        (context, index) {
                          final subject = orderedSubjects[index];
                          return SubjectCard(
                            key: ValueKey(subject.key),
                            subject: subject,
                            language: language,
                            glow: true,
                            caption: _caption(subject.key, language),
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
