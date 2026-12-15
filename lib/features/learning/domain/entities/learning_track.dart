import 'package:equatable/equatable.dart';

/// Tipo de etapa. Valores iguais a `learning_track_steps.kind`.
enum StepKind {
  theory,
  practice,
  mixed,
  review,
  assessment,
  mock,
  flashcards,
  errorReview;

  static StepKind fromWire(String? v) => switch (v) {
    'theory' => theory,
    'practice' => practice,
    'review' => review,
    'assessment' => assessment,
    'mock' => mock,
    'flashcards' => flashcards,
    'error_review' => errorReview,
    _ => mixed,
  };
}

enum StepState { notStarted, inProgress, completed, locked }

class LearningTrackSummary {
  const LearningTrackSummary({
    required this.id,
    required this.slug,
    required this.title,
    required this.subjects,
    required this.stepCount,
    this.description,
    this.estimatedMinutes,
    this.completedSteps = 0,
    this.enrolled = false,
    this.completed = false,
    this.pendingNewSteps = 0,
    this.category,
  });

  final String id;
  final String slug;
  final String title;
  final String? description;

  /// Matérias (chaves de `catalog_nodes.subject`) envolvidas.
  final List<String> subjects;
  final int stepCount;
  final int? estimatedMinutes;
  final int completedSteps;
  final bool enrolled;

  /// 'enem' | 'vestibular' | 'concurso' | null (geral).
  final String? category;

  /// Marco do servidor: a matrícula foi concluída um dia (nunca volta a
  /// false, mesmo que a trilha ganhe etapas depois).
  final bool completed;

  /// Etapas adicionadas depois da conclusão (0 se não concluída).
  final int pendingNewSteps;

  bool get inProgress => enrolled && !completed;
  double get progress => stepCount == 0 ? 0 : completedSteps / stepCount;
}

class TrackStep {
  const TrackStep({
    required this.id,
    required this.position,
    required this.kind,
    required this.title,
    required this.state,
    required this.nodeIds,
    this.objective,
    this.sheetSlugs = const [],
    this.theoryDone = false,
    this.practiceTarget = 0,
    this.practiceAnswered = 0,
    this.practiceAvailable = 0,
    this.practiceCorrect = 0,
    this.passPct,
    this.estimatedMinutes,
  });

  final String id;
  final int position;
  final StepKind kind;
  final String title;
  final String? objective;
  final StepState state;

  /// Tópicos do catálogo cobertos pela etapa (prática usa questões deles).
  final List<String> nodeIds;
  final List<String> sheetSlugs;
  final bool theoryDone;

  /// Meta de questões; 0 quando a etapa não tem prática.
  final int practiceTarget;
  final int practiceAnswered;

  /// Questões serváveis hoje; < [practiceTarget] ⇒ a UI explica, sem quebrar.
  final int practiceAvailable;

  /// Respondidas hoje certas (a última resposta de cada questão vale).
  final int practiceCorrect;

  /// Acerto mínimo (%) para concluir a prática; só a avaliação final tem.
  final int? passPct;
  final int? estimatedMinutes;

  bool get hasTheory => sheetSlugs.isNotEmpty;
  bool get hasPractice => practiceTarget > 0;

  /// Meta efetiva: a da etapa, ou o que existe de questões se for menos.
  int get practiceGoal =>
      practiceAvailable < practiceTarget ? practiceAvailable : practiceTarget;

  /// Respondidas limitadas à meta (as respostas de outras etapas do mesmo
  /// tópico também contam, então o bruto pode passar da meta). Etapa
  /// concluída mostra a meta cheia: o marco é definitivo, mas o bruto muda
  /// quando o objetivo (categoria) ou o banco de questões muda.
  int get practiceProgress =>
      state == StepState.completed || practiceAnswered > practiceGoal
      ? practiceGoal
      : practiceAnswered;

  /// Acerto atual em % (0 sem respostas).
  int get scorePct => practiceAnswered == 0
      ? 0
      : (practiceCorrect * 100 / practiceAnswered).round();

  /// Mesma regra do servidor: sem mínimo, ou acerto*100 >= mínimo*respondidas.
  bool get passScoreMet =>
      passPct == null || practiceCorrect * 100 >= passPct! * practiceAnswered;
  bool get practiceUnavailable => hasPractice && practiceAvailable == 0;

  static final _modeSuffix = RegExp(
    r'\s*[:\-–—]\s*(teoria e prática|theory and practice|teoría y práctica)\s*$',
    caseSensitive: false,
  );

  /// Título sem o sufixo "teoria e prática" (o tipo já aparece ao lado).
  String get displayTitle => stripModeSuffix(title);

  static String stripModeSuffix(String title) =>
      title.replaceFirst(_modeSuffix, '');

  /// Tipo mostrado ao aluno: uma etapa mista sem questões (ou sem fichas) é
  /// apresentada só pelo que existe. Não altera conclusão nem progresso.
  StepKind get shownKind {
    if (kind != StepKind.mixed) return kind;
    final practice = hasPractice && !practiceUnavailable;
    if (hasTheory && !practice) return StepKind.theory;
    if (!hasTheory && practice) return StepKind.practice;
    return kind;
  }
}

class LearningTrackDetail {
  const LearningTrackDetail({
    required this.summary,
    required this.steps,
    this.objectives = const [],
    this.requestedLocaleServed = true,
  });

  final LearningTrackSummary summary;
  final List<String> objectives;
  final List<TrackStep> steps;
  final bool requestedLocaleServed;

  /// Primeira etapa não concluída e liberada, ou null se terminou.
  TrackStep? get nextStep {
    for (final s in steps) {
      if (s.state != StepState.completed && s.state != StepState.locked) {
        return s;
      }
    }
    return null;
  }
}

/// O que a Home mostra em "Continue estudando". Null ⇒ nada iniciado.
/// O que o aluno retoma: a trilha em andamento ou uma ficha aberta e não lida.
enum ContinueKind { track, sheet }

class ContinueLearning {
  const ContinueLearning({
    this.kind = ContinueKind.track,
    this.readProgress = 0,
    required this.trackSlug,
    required this.trackTitle,
    required this.stepTitle,
    required this.completedSteps,
    required this.stepCount,
    this.sheetSlug,
    this.completed = false,
    this.pendingNewSteps = 0,
  });

  final ContinueKind kind;

  /// Só em [ContinueKind.track]: trilha já concluída que ganhou etapas.
  final bool completed;
  final int pendingNewSteps;

  /// Só em [ContinueKind.sheet]: quanto da ficha já foi lido (0..1).
  final double readProgress;

  /// Em [ContinueKind.sheet] vazio; [trackTitle] traz o título do tópico e
  /// [stepTitle] o da ficha.
  final String trackSlug;
  final String trackTitle;
  final String stepTitle;
  final int completedSteps;
  final int stepCount;

  /// Última ficha aberta/pendente, quando a próxima ação é ler.
  final String? sheetSlug;
}

/// Onde há Teoria e Trilhas publicadas para o objetivo atual
/// (`get_learning_availability`). [none] = esconder tudo.
class LearningAvailability extends Equatable {
  const LearningAvailability({
    this.theorySubjects = const [],
    this.trackSubjects = const [],
    this.hasTheory = false,
    this.hasTracks = false,
  });

  static const none = LearningAvailability();

  final List<String> theorySubjects;
  final List<String> trackSubjects;
  final bool hasTheory;
  final bool hasTracks;

  @override
  List<Object?> get props => [
    theorySubjects,
    trackSubjects,
    hasTheory,
    hasTracks,
  ];
}
