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
import 'package:aura/features/content_category/domain/subject_area.dart';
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
  String? _area; // filtro de área salvo do objetivo atual (null = todas)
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
    _area = _categoryCubit.savedArea(category);
    if (_subjectKeys != null) setState(() => _subjectKeys = null);
    final keys = await sl<SubjectCatalogRepository>().subjectKeys(category);
    if (!mounted || id != _requestId) return;
    setState(() => _subjectKeys = keys);
  }

  String? _caption(String key, PracticeStrings t) {
    if (key == Subject.redacao.key) return null;
    final n = sl<SubjectCatalogRepository>().countOf(_categoryCubit.state, key);
    return n == null || n <= 0 ? null : t.questionCount(n);
  }

  void _selectArea(ContentCategory category, String? area) {
    setState(() => _area = area);
    _categoryCubit.saveArea(category, area);
  }

  // Áreas com matérias neste objetivo (+ "Outras" se algo ficou sem grupo).
  List<(String, String)> _areaChips(
    ContentCategory category,
    List<String> keys,
    AppLanguage language,
    PracticeStrings t,
  ) => [
    for (final a in SubjectArea.of(category))
      if (keys.any(a.subjects.contains)) (a.id, a.label(language)),
    if (SubjectArea.filter(category, keys, SubjectArea.otherId).isNotEmpty)
      (SubjectArea.otherId, t.otherAreas),
  ];

  // Redação também é um card da grade; tocar abre a tela de redação.
  Widget _card(
    BuildContext context,
    SubjectLike subject,
    AppLanguage language,
    PracticeStrings t,
  ) => SubjectCard(
    key: ValueKey(subject.key),
    subject: subject,
    language: language,
    glow: true,
    caption: _caption(subject.key, t),
    onTap: () => _openSubject(context, subject, language),
  );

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
    final category = _categoryCubit.state;
    final chips = keys == null
        ? const <(String, String)>[]
        : _areaChips(category, keys, language, t);
    // Filtro salvo que não existe mais neste objetivo: mostra tudo.
    final area = chips.any((c) => c.$1 == _area) ? _area : null;
    final orderedSubjects = keys == null
        ? const <SubjectLike>[]
        : [
            for (final key in SubjectArea.filter(category, keys, area))
              subjectFromKey(key),
          ];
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
                if (chips.length > 1)
                  SliverToBoxAdapter(
                    child: _AreaChips(
                      chips: chips,
                      selected: area,
                      allLabel: t.allAreas,
                      onSelected: (id) => _selectArea(category, id),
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
                    // Altura pelo conteúdo: cada linha tem a altura do maior
                    // card dela (sem espaço sobrando), e fonte grande vira
                    // coluna única.
                    sliver: Builder(
                      builder: (context) {
                        const gap = 12.0;
                        final maxExtent = textScale > 1.15 ? 600.0 : 280.0;
                        final columns =
                            ((box.maxWidth - 2 * side) / (maxExtent + gap))
                                .ceil()
                                .clamp(1, 12);
                        final rows = (orderedSubjects.length / columns).ceil();
                        return SliverList.builder(
                          itemCount: rows,
                          itemBuilder: (context, row) => Padding(
                            padding: const EdgeInsets.only(bottom: gap),
                            child: IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (var c = 0; c < columns; c++) ...[
                                    if (c > 0) const SizedBox(width: gap),
                                    Expanded(
                                      child:
                                          row * columns + c <
                                              orderedSubjects.length
                                          ? _card(
                                              context,
                                              orderedSubjects[row * columns +
                                                  c],
                                              language,
                                              t,
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      },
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

/// Filtros de área: "Todas" + áreas do objetivo, numa linha rolável.
class _AreaChips extends StatefulWidget {
  const _AreaChips({
    required this.chips,
    required this.selected,
    required this.allLabel,
    required this.onSelected,
  });

  final List<(String, String)> chips;
  final String? selected;
  final String allLabel;
  final ValueChanged<String?> onSelected;

  @override
  State<_AreaChips> createState() => _AreaChipsState();
}

class _AreaChipsState extends State<_AreaChips> {
  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(_AreaChips old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) _reveal();
  }

  // Filtro salvo pode estar fora da vista: rola até ele.
  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final c = _selectedKey.currentContext;
    if (c != null && c.mounted) {
      Scrollable.ensureVisible(
        c,
        alignment: 0.5,
        duration: const Duration(milliseconds: 250),
      );
    }
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final chips = widget.chips;
    final selected = widget.selected;
    Widget chip(String label, bool on, VoidCallback onTap) => Semantics(
      key: on ? _selectedKey : null,
      button: true,
      selected: on,
      child: Material(
        color: on
            ? colors.auraViolet.withValues(alpha: 0.22)
            : Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(color: on ? colors.auraViolet : colors.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              label,
              style: TextStyle(
                color: on ? colors.textPrimary : colors.textSecondary,
                fontWeight: on ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
    // Row dentro de scroll (e não ListView): todos os chips existem, então o
    // salvo sempre pode ser rolado para a vista.
    return SizedBox(
      height: 56,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageHorizontal,
          0,
          AppSpacing.pageHorizontal,
          12,
        ),
        child: Row(
          children: [
            chip(
              widget.allLabel,
              selected == null,
              () => widget.onSelected(null),
            ),
            for (final (id, label) in chips) ...[
              const SizedBox(width: 8),
              chip(label, selected == id, () => widget.onSelected(id)),
            ],
          ],
        ),
      ),
    );
  }
}
