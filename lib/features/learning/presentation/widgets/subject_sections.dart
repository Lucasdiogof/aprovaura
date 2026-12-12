import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' hide StepState;
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/l10n/learning_strings.dart';
import 'package:aura/features/learning/presentation/cubit/learning_availability_cubit.dart';
import 'package:aura/features/learning/presentation/cubit/theory_list_cubit.dart';
import 'package:aura/features/learning/presentation/learning_navigation.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_list_view.dart';
import 'package:aura/features/learning/presentation/widgets/learning_focus_ring.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';

enum SubjectSection { questions, theory, trails }

/// Abas da matéria que têm conteúdo publicado: Questões sempre; Teoria e
/// Trilhas só quando o servidor diz que a matéria tem.
List<SubjectSection> subjectSectionsFor(
  LearningAvailability availability,
  String subject,
) => [
  SubjectSection.questions,
  if (availability.theorySubjects.contains(subject)) SubjectSection.theory,
  if (availability.trackSubjects.contains(subject)) SubjectSection.trails,
];

/// Abas compactas Questões | Teoria | Trilhas da matéria (sem chips). Com
/// uma aba só, não renderiza nada. Com [placeholder], desenha só o contorno
/// vazio na mesma altura (reserva o espaço enquanto a disponibilidade chega).
class SubjectSectionTabs extends StatelessWidget {
  const SubjectSectionTabs({
    required this.selected,
    required this.onChanged,
    required this.accentColor,
    this.sections = SubjectSection.values,
    this.placeholder = false,
    super.key,
  });

  /// Barra-esqueleto, sem rótulos, toque nem semântica.
  final bool placeholder;

  final SubjectSection selected;
  final ValueChanged<SubjectSection> onChanged;
  final Color accentColor;

  /// Abas visíveis, na ordem.
  final List<SubjectSection> sections;

  @override
  Widget build(BuildContext context) {
    if (!placeholder && sections.length < 2) return const SizedBox.shrink();
    final t = LearningStrings(context.watch<LocaleCubit>().state);
    final colors = context.colors;
    final labels = {
      SubjectSection.questions: t.tabQuestions,
      SubjectSection.theory: t.tabTheory,
      SubjectSection.trails: t.tabTrails,
    };
    final bar = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            // Todas as abas na mesma altura, mesmo com fonte grande.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, s) in sections.indexed)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: s == selected,
                        label: labels[s],
                        excludeSemantics: true,
                        // Sem isto o excludeSemantics descarta o toque do
                        // InkWell e o leitor de tela não ativa a aba.
                        onTap: () => onChanged(s),
                        child: CallbackShortcuts(
                          bindings: {
                            const SingleActivator(
                              LogicalKeyboardKey.arrowLeft,
                            ): () =>
                                _move(i - 1, forward: false),
                            const SingleActivator(
                              LogicalKeyboardKey.arrowRight,
                            ): () =>
                                _move(i + 1, forward: true),
                          },
                          child: LearningFocusRing(
                            radius: 9,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(9),
                              onTap: () => onChanged(s),
                              child: _tab(s, labels[s]!, colors),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (!placeholder) return bar;
    // Mesmos rótulos, invisíveis: a altura acompanha a fonte do usuário.
    return ExcludeSemantics(
      child: IgnorePointer(child: ExcludeFocus(child: bar)),
    );
  }

  /// Setas esquerda/direita: seleciona a aba vizinha e leva o foco junto.
  void _move(int i, {required bool forward}) {
    if (i < 0 || i >= sections.length) return;
    onChanged(sections[i]);
    final focus = FocusManager.instance.primaryFocus;
    forward ? focus?.nextFocus() : focus?.previousFocus();
  }

  Widget _tab(SubjectSection s, String label, AppColors colors) {
    final on = s == selected && !placeholder;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      // O fundo tingido sozinho fica ~1.3:1 contra a superfície; a borda
      // (textSecondary, >= 7:1) marca a aba selecionada sem depender da cor.
      decoration: BoxDecoration(
        color: on ? accentColor.withValues(alpha: 0.16) : null,
        borderRadius: BorderRadius.circular(9),
        // Borda sempre presente (transparente fora da selecionada): ela
        // ocupa espaço, e assim trocar de aba ou sair do esqueleto não muda a
        // altura da barra com fonte grande.
        border: Border.all(
          color: on ? colors.textSecondary : Colors.transparent,
          width: 1.5,
        ),
      ),
      // Rótulos de uma palavra: com fonte grande encolhem só o necessário
      // para caber, em vez de partir a palavra ("Questõ/es").
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: s == selected ? FontWeight.w700 : FontWeight.w500,
            color: placeholder
                ? Colors.transparent
                : on
                ? colors.textPrimary
                : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Corpo da aba Teoria: fichas da matéria agrupadas por tópico.
class SubjectTheoryTab extends StatelessWidget {
  const SubjectTheoryTab({required this.subject, super.key});

  final String subject;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TheoryListCubit(
        sl<LearningRepository>(),
        subject: subject,
        monitor: sl<ConnectionMonitor>(),
      ),
      child: BlocBuilder<TheoryListCubit, TheoryListState>(
        builder: (context, state) {
          final titles = <String, String>{
            if (state is TheoryListLoaded)
              for (final s in state.sheets)
                if (s.nodeTitle != null) s.catalogNodeId: s.nodeTitle!,
          };
          return TheoryListView(
            groupByTopic: true,
            topicTitles: titles,
            onOpen: (sheet) =>
                LearningNavigation.openSheet(context, sheet.slug),
          );
        },
      ),
    );
  }
}

/// Ícone da barra do tópico que leva à teoria dele; some quando a matéria
/// não tem teoria publicada ou o tópico não tem ficha (nada de botão que
/// abre uma tela vazia).
class TopicTheoryButton extends StatefulWidget {
  const TopicTheoryButton({
    required this.catalogNodeId,
    required this.subject,
    super.key,
  });

  final String catalogNodeId;
  final String subject;

  @override
  State<TopicTheoryButton> createState() => _TopicTheoryButtonState();
}

class _TopicTheoryButtonState extends State<TopicTheoryButton> {
  late final Future<bool> _has = _check();

  Future<bool> _check() async {
    if (!sl.isRegistered<LearningRepository>()) return false;
    final repo = sl<LearningRepository>();
    final available = await LearningAvailabilityStore.of(repo).fetch();
    if (available is! Success<LearningAvailability> ||
        !available.data.theorySubjects.contains(widget.subject)) {
      return false;
    }
    final r = await repo.listSheets(catalogNodeId: widget.catalogNodeId);
    return switch (r) {
      Success(:final data) => data.isNotEmpty,
      _ =>
        (await repo.cachedSheets(
              catalogNodeId: widget.catalogNodeId,
            ))?.isNotEmpty ??
            false,
    };
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _has,
      builder: (context, snap) {
        if (snap.data != true) return const SizedBox.shrink();
        final t = LearningStrings(context.watch<LocaleCubit>().state);
        return IconButton(
          tooltip: t.topicTheory,
          icon: const Icon(Icons.menu_book_outlined),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: RouteSettings(
                name: 'theory-topic/${widget.catalogNodeId}',
              ),
              builder: (_) =>
                  _TopicTheoryPage(catalogNodeId: widget.catalogNodeId),
            ),
          ),
        );
      },
    );
  }
}

class _TopicTheoryPage extends StatelessWidget {
  const _TopicTheoryPage({required this.catalogNodeId});

  final String catalogNodeId;

  @override
  Widget build(BuildContext context) {
    final t = LearningStrings(context.watch<LocaleCubit>().state);
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Column(
        children: [
          ModernAppBar(title: t.tabTheory, showBackButton: true),
          Expanded(
            child: BlocProvider(
              create: (_) => TheoryListCubit(
                sl<LearningRepository>(),
                catalogNodeId: catalogNodeId,
                monitor: sl<ConnectionMonitor>(),
              ),
              child: TheoryListView(
                onOpen: (s) => LearningNavigation.openSheet(context, s.slug),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
