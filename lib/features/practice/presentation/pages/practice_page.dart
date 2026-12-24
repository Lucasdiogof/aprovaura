import 'dart:async';

import 'package:aura/shared/widgets/modern_app_bar.dart';
import 'package:aura/core/router/app_router.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/shared/widgets/aura/aura_animated_border.dart';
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
import 'package:aura/shared/widgets/aura_bottom_nav_bar.dart';

/// One block of the list: an area of the objective and its subjects.
typedef _Section = ({String id, String label, List<String> subjects});

/// The catalog, one card per subject, grouped by area. Practising a specific
/// subject means starting here; the shortcuts that pick questions across
/// subjects live on Home. The chips above are shortcuts into the list.
class PracticePage extends StatefulWidget {
  const PracticePage({super.key});

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> {
  // Height of the pinned chip row; sections stop right under it.
  static const _chipsHeight = 70.0;
  static const _sectionMargin = 12.0;
  static const _sectionPad = 12.0;
  static const _sectionRadius = 24.0;

  // Subjects of the selected objective (null while loading). A tab already
  // seen opens with what the repository remembers and is revalidated in the
  // background; a late answer for a tab no longer selected is dropped.
  final _categoryCubit = sl<ContentCategoryCubit>();
  final _scroll = ScrollController();
  final _sectionKeys = <String, GlobalKey>{};
  StreamSubscription<ContentCategory>? _categorySub;
  List<String>? _subjectKeys;
  String? _area; // seção em destaque (null = todas, sem destaque)
  // Último filtro tocado (salvo): vem logo depois de "Todas" nos chips. Fixo
  // durante a visita, para os chips não se reordenarem enquanto se rola.
  String? _firstChip;
  int _requestId = 0;
  int _scrollToken = 0;
  bool _jumping = false;

  // True while the list is moving: the running light rests meanwhile (the
  // thin outline still marks the section), since painting its blur on every
  // scrolled frame was the one thing that made scrolling heavier.
  final _scrolling = ValueNotifier<bool>(false);
  Timer? _restTimer;

  @override
  void initState() {
    super.initState();
    _categoryCubit.reload();
    _scroll.addListener(_syncAreaWithScroll);
    _categorySub = _categoryCubit.stream.listen(_loadSubjects);
    _loadSubjects(_categoryCubit.state);
  }

  @override
  void dispose() {
    _categorySub?.cancel();
    _restTimer?.cancel();
    _scrolling.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadSubjects(ContentCategory category) async {
    final id = ++_requestId;
    final repo = sl<SubjectCatalogRepository>();
    final cached = repo.peekSubjectKeys(category);
    // A tela sempre abre em "Todas", no topo, sem destaque.
    _area = null;
    _firstChip = _categoryCubit.savedArea(category);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    if (!identical(cached, _subjectKeys)) setState(() => _subjectKeys = cached);
    final keys = await repo.subjectKeys(category);
    if (!mounted || id != _requestId) return;
    if (!listEquals(keys, _subjectKeys)) setState(() => _subjectKeys = keys);
  }

  bool _onScrollNotification(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollEndNotification) {
      _restTimer?.cancel();
      _restTimer = Timer(
        const Duration(milliseconds: 250),
        () => _scrolling.value = false,
      );
    } else if (n is ScrollStartNotification || n is ScrollUpdateNotification) {
      _restTimer?.cancel();
      _scrolling.value = true;
    }
    return false;
  }

  GlobalKey _keyOf(String id) => _sectionKeys.putIfAbsent(id, GlobalKey.new);

  /// Where section [id] starts in the scroll space, or null if not laid out.
  double? _sectionTop(String id) {
    final render = _sectionKeys[id]?.currentContext?.findRenderObject();
    if (render == null || !render.attached) return null;
    return RenderAbstractViewport.maybeOf(
      render,
    )?.getOffsetToReveal(render, 0).offset;
  }

  List<_Section> _sectionsNow = const [];

  void _setArea(String? id, {bool save = true}) {
    if (id == _area) return;
    setState(() => _area = id);
    if (save) unawaited(_categoryCubit.saveArea(_categoryCubit.state, id));
  }

  /// Manual scrolling moves the highlight to the section under the chips.
  void _syncAreaWithScroll() {
    if (_jumping || !_scroll.hasClients || _sectionsNow.length < 2) return;
    final p = _scroll.position;
    // getOffsetToReveal already counts the pinned chip row: a section is
    // "current" once its top is within reach of the chips' bottom edge.
    final line = p.pixels + 24;
    String? current;
    for (final s in _sectionsNow) {
      final top = _sectionTop(s.id);
      if (top != null && top <= line) current = s.id;
    }
    if (p.maxScrollExtent > 0 && p.pixels >= p.maxScrollExtent - 2) {
      current = _sectionsNow.last.id;
    }
    _setArea(current, save: false);
  }

  Future<void> _goTo(String? id) async {
    // "Todas" não apaga o último filtro usado.
    _setArea(id, save: id != null);
    if (!_scroll.hasClients) return;
    final top = id == null ? 0.0 : _sectionTop(id);
    if (top == null) return;
    final p = _scroll.position;
    final target = id == null ? 0.0 : top.clamp(0.0, p.maxScrollExtent);
    final token = ++_scrollToken;
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(target);
      return;
    }
    _jumping = true;
    await _scroll.animateTo(
      target,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
    );
    if (token == _scrollToken) _jumping = false;
  }

  // Áreas com matérias neste objetivo (+ "Outras" se algo ficou sem grupo),
  // na ordem e com os nomes dos filtros.
  List<_Section> _sections(
    ContentCategory category,
    List<String> keys,
    AppLanguage language,
    PracticeStrings t,
  ) => [
    for (final a in SubjectArea.of(category))
      if (keys.any(a.subjects.contains))
        (
          id: a.id,
          label: a.label(language),
          subjects: SubjectArea.filter(category, keys, a.id),
        ),
    if (SubjectArea.filter(category, keys, SubjectArea.otherId) case final other
        when other.isNotEmpty)
      (id: SubjectArea.otherId, label: t.otherAreas, subjects: other),
  ];

  // Redação também é um card da lista; tocar abre a tela de redação.
  Widget _card(
    BuildContext context,
    String sectionId,
    SubjectLike subject,
    AppLanguage language,
  ) => SubjectCard(
    key: ValueKey('$sectionId/${subject.key}'),
    subject: subject,
    language: language,
    glow: true,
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
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: essayThemesRouteName),
          builder: (_) => const EssayThemesPage(),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            CatalogListPage(subject: subject, title: subject.label(language)),
      ),
    );
  }

  Widget _grid(
    BuildContext context,
    _Section section,
    AppLanguage language,
    double width,
  ) {
    // Altura pelo conteúdo: cada linha tem a altura do maior card dela (sem
    // espaço sobrando), e fonte grande vira coluna única.
    const gap = 12.0;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final maxExtent = textScale > 1.15 ? 600.0 : 280.0;
    final columns = (width / (maxExtent + gap)).ceil().clamp(1, 12);
    final subjects = [for (final k in section.subjects) subjectFromKey(k)];
    final rows = (subjects.length / columns).ceil();
    return Column(
      children: [
        for (var row = 0; row < rows; row++)
          Padding(
            padding: EdgeInsets.only(top: row == 0 ? 0 : gap),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var c = 0; c < columns; c++) ...[
                    if (c > 0) const SizedBox(width: gap),
                    Expanded(
                      child: row * columns + c < subjects.length
                          ? _card(
                              context,
                              section.id,
                              subjects[row * columns + c],
                              language,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    final t = PracticeStrings(language);
    final homeStrings = HomeStrings(language);
    final keys = _subjectKeys;
    final category = _categoryCubit.state;
    final sections = keys == null
        ? const <_Section>[]
        : _sections(category, keys, language, t);
    _sectionsNow = sections;
    // Destaque salvo que não existe mais neste objetivo: sem destaque.
    final area = sections.any((s) => s.id == _area) ? _area : null;
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.background,
      body: Column(
        children: [
          ModernAppBar(
            title: t.pageTitle,
            subtitle: homeStrings.chooseSubjectHeading,
          ),
          Expanded(
            child: SafeArea(
              top: false,
              // The shell reports the floating bar as bottom inset: applying
              // it here would cut the list above the glass.
              bottom: false,
              child: LayoutBuilder(
                builder: (context, box) {
                  // Mesma margem lateral do Início e do Perfil: a tela ocupa a largura toda.
                  const side = AppSpacing.pageHorizontal;
                  final gridWidth = box.maxWidth - 2 * side;
                  return NotificationListener<ScrollNotification>(
                    onNotification: _onScrollNotification,
                    child: CustomScrollView(
                      controller: _scroll,
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(side, 16, side, 0),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                BlocBuilder<
                                  ContentCategoryCubit,
                                  ContentCategory
                                >(
                                  bloc: _categoryCubit,
                                  builder: (context, category) =>
                                      ContentCategoryTabBar(
                                        selected: category,
                                        language: language,
                                        onChanged: _categoryCubit.select,
                                      ),
                                ),
                                const SizedBox(height: 12),
                              ],
                            ),
                          ),
                        ),
                        if (sections.length > 1)
                          SliverPersistentHeader(
                            pinned: true,
                            delegate: _ChipsHeader(
                              height: _chipsHeight,
                              color: colors.background,
                              child: _AreaChips(
                                chips: [
                                  for (final s in [
                                    ...sections.where(
                                      (s) => s.id == _firstChip,
                                    ),
                                    ...sections.where(
                                      (s) => s.id != _firstChip,
                                    ),
                                  ])
                                    (s.id, s.label),
                                ],
                                selected: area,
                                allLabel: t.allAreas,
                                onSelected: _goTo,
                              ),
                            ),
                          ),
                        if (keys == null)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(child: AppAuraLoader.medium()),
                          )
                        else if (sections.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Center(
                                child: Text(
                                  t.categoryComingSoon,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: colors.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              side - _sectionMargin,
                              sections.length > 1 ? 0 : 8,
                              side - _sectionMargin,
                              AuraBottomNavBar.clearance(context),
                            ),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                children: [
                                  for (final s in sections)
                                    _AreaSection(
                                      key: _keyOf(s.id),
                                      title: s.label,
                                      selected: s.id == area,
                                      scrolling: _scrolling,
                                      radius: _sectionRadius,
                                      padding: _sectionPad,
                                      child: _grid(
                                        context,
                                        s,
                                        language,
                                        gridWidth,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// An area: title and its cards. The selected one wears the running light of
/// the profile level card around the whole block; the 1px outline is always
/// there (transparent when off) so selecting never moves anything.
class _AreaSection extends StatelessWidget {
  const _AreaSection({
    required this.title,
    required this.selected,
    required this.scrolling,
    required this.radius,
    required this.padding,
    required this.child,
    super.key,
  });

  final String title;
  final bool selected;
  final ValueListenable<bool> scrolling;
  final double radius;
  final double padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final still = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: ValueListenableBuilder<bool>(
        valueListenable: scrolling,
        builder: (context, moving, child) => AuraAnimatedBorder(
          active: selected && !moving,
          borderRadius: radius,
          child: child!,
        ),
        child: AnimatedContainer(
          duration: still ? Duration.zero : const Duration(milliseconds: 250),
          padding: EdgeInsets.all(padding),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: selected
                  ? colors.auraViolet.withValues(alpha: 0.28)
                  : Colors.transparent,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 16,
                      decoration: BoxDecoration(
                        color: colors.auraViolet,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipsHeader extends SliverPersistentHeaderDelegate {
  const _ChipsHeader({
    required this.height,
    required this.color,
    required this.child,
  });

  final double height;
  final Color color;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      ColoredBox(
        color: color,
        child: SizedBox(height: height, child: child),
      );

  @override
  bool shouldRebuild(_ChipsHeader old) => true;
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

  // O filtro selecionado fica à vista: rola só a linha horizontal (o
  // ensureVisible do Scrollable moveria também a lista vertical).
  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final c = _selectedKey.currentContext;
    if (c == null || !c.mounted) return;
    final scrollable = Scrollable.maybeOf(c);
    final render = c.findRenderObject();
    if (scrollable == null || render == null) return;
    scrollable.position.ensureVisible(
      render,
      alignment: 0.5,
      duration: MediaQuery.disableAnimationsOf(c)
          ? Duration.zero
          : const Duration(milliseconds: 250),
    );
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
    // selecionado sempre pode ser rolado para a vista.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        14,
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
    );
  }
}
