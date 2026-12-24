import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/domain/subject_area.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_summary.dart';
import 'package:aura/features/flashcards/l10n/flashcard_strings.dart';
import 'package:aura/features/flashcards/presentation/flashcard_hub_cubit.dart';
import 'package:aura/features/flashcards/presentation/flashcard_setup.dart';
import 'package:aura/features/flashcards/presentation/flashcard_widgets.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/content_width.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

String _fold(String s) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const to = 'aaaaaeeeeiiiiooooouuuuc';
  final lower = s.toLowerCase();
  final b = StringBuffer();
  for (final r in lower.runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b.toString();
}

/// Matérias de uma categoria, agrupadas pelas áreas do Praticar (sem nível
/// extra). Busca só aparece quando a lista é longa.
class FlashcardCategoryPage extends StatefulWidget {
  const FlashcardCategoryPage({super.key, required this.category});
  final ContentCategory category;

  @override
  State<FlashcardCategoryPage> createState() => _FlashcardCategoryPageState();
}

class _FlashcardCategoryPageState extends State<FlashcardCategoryPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleCubit>().state;
    final t = FlashcardStrings(lang);
    final colors = context.colors;
    final cat = widget.category;
    return Scaffold(
      backgroundColor: colors.background,
      body: Column(
        children: [
          ModernAppBar(title: cat.label(lang), showBackButton: true),
          Expanded(
            child: BlocBuilder<FlashcardHubCubit, FlashcardHubState>(
              builder: (context, s) {
                final all = s.subjectsOf(cat);
                String labelOf(FlashcardSubjectSummary x) =>
                    subjectFromKey(x.subject).label(lang);
                final q = _fold(_query.trim());
                final shown = [
                  for (final x in all)
                    if (q.isEmpty || _fold(labelOf(x)).contains(q)) x,
                ]..sort((a, b) => labelOf(a).compareTo(labelOf(b)));
                final byKey = {for (final x in shown) x.subject: x};
                final groups = <(String?, List<FlashcardSubjectSummary>)>[];
                if (q.isEmpty) {
                  final used = <String>{};
                  for (final a in SubjectArea.of(cat)) {
                    final xs = [
                      for (final x in shown)
                        if (a.subjects.contains(x.subject)) x,
                    ];
                    if (xs.isNotEmpty) {
                      groups.add((a.label(lang), xs));
                      used.addAll(xs.map((x) => x.subject));
                    }
                  }
                  final rest = [
                    for (final x in byKey.values)
                      if (!used.contains(x.subject)) x,
                  ];
                  if (rest.isNotEmpty) groups.add((null, rest));
                } else {
                  groups.add((null, shown));
                }
                final headers = groups.length > 1 || groups.first.$1 != null;
                return ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageHorizontal,
                    vertical: 16,
                  ),
                  children: [
                    if (all.length > 8) ...[
                      TextField(
                        decoration: InputDecoration(
                          hintText: t.searchSubject,
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: colors.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: colors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: colors.border),
                          ),
                        ),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (shown.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 32),
                        child: Text(
                          t.noSubjectFound,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.textSecondary),
                        ),
                      ),
                    for (final (label, xs) in groups) ...[
                      if (headers)
                        Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 4),
                          child: Text(
                            label ?? t.subjectsHeading,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ...appColumnRows(context, gap: AppSpacing.xl, [
                        for (final x in xs)
                          FcRow(
                            icon: subjectFromKey(x.subject).icon,
                            title: labelOf(x),
                            subtitle: t.cardsAndStudied(x.total, x.studied),
                            progress: x.total == 0 ? 0 : x.studied / x.total,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                settings: RouteSettings(
                                  name:
                                      'flashcards/${cat.dbValue}/${x.subject}',
                                ),
                                builder: (_) => BlocProvider.value(
                                  value: context.read<FlashcardHubCubit>(),
                                  child: FlashcardSubjectPage(
                                    category: cat,
                                    subject: x.subject,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ]),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Uma matéria: progresso compacto, ação principal e tópicos.
class FlashcardSubjectPage extends StatelessWidget {
  const FlashcardSubjectPage({
    super.key,
    required this.category,
    required this.subject,
  });
  final ContentCategory category;
  final String subject;

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleCubit>().state;
    final t = FlashcardStrings(lang);
    final colors = context.colors;
    final hub = context.read<FlashcardHubCubit>();
    final label = subjectFromKey(subject).label(lang);
    return Scaffold(
      backgroundColor: colors.background,
      body: Column(
        children: [
          ModernAppBar(title: label, showBackButton: true),
          Expanded(
            child: BlocBuilder<FlashcardHubCubit, FlashcardHubState>(
              builder: (context, s) {
                final x = s
                    .subjectsOf(category)
                    .where((e) => e.subject == subject)
                    .firstOrNull;
                if (x == null) {
                  return Center(
                    child: Text(t.emptyTitle(FlashcardEmptyReason.noCards)),
                  );
                }
                final topics = [...x.topics]
                  ..sort((a, b) => a.nodeTitle.compareTo(b.nodeTitle));
                return ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageHorizontal,
                    vertical: 16,
                  ),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.08),
                        border: Border.all(
                          color: colors.primary.withValues(alpha: 0.22),
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.letsMemorize,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t.subjectBlurb,
                            style: TextStyle(color: colors.textSecondary),
                          ),
                          const SizedBox(height: 14),
                          FcProgressBar(
                            x.total == 0 ? 0 : x.studied / x.total,
                            height: 5,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t.cardsStudiedOf(x.studied, x.total),
                            style: TextStyle(
                              fontSize: 13,
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          AppActionWidth(
                            child: AppButton(
                              label: t.studySubject,
                              onPressed: () => FlashcardStart.run(
                                context,
                                hub,
                                base: FlashcardScope(
                                  subject: subject,
                                  category: category.dbValue,
                                ),
                                title: label,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      t.studyByTopic,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ...appColumnRows(context, gap: AppSpacing.xl, [
                      for (final topic in topics)
                        FcRow(
                          icon: Icons.style_outlined,
                          title: topic.nodeTitle,
                          subtitle: t.studiedOf(topic.studied, topic.total),
                          progress: topic.total == 0
                              ? 0
                              : topic.studied / topic.total,
                          onTap: () => FlashcardStart.run(
                            context,
                            hub,
                            base: FlashcardScope(
                              nodeId: topic.nodeId,
                              subject: subject,
                              category: category.dbValue,
                            ),
                            title: topic.nodeTitle,
                            subtitle: label,
                          ),
                        ),
                    ]),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
