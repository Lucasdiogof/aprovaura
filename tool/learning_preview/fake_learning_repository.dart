import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/learning/data/learning_models.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';

import 'fixtures.dart';

/// Repositorio em memoria alimentado por fixtures.dart (sem rede). Progresso
/// de leitura, favoritos e etapas muda em memoria e zera ao recarregar.
class FakeLearningRepository implements LearningRepository {
  FakeLearningRepository({required this.language});

  /// Idioma atual da UI (lido a cada chamada).
  final AppLanguage Function() language;

  /// Simula falha de conexao nas leituras.
  bool offline = false;

  /// Falha de servidor (erro genérico) nas leituras.
  bool serverError = false;

  /// Listas vazias (matéria sem teoria/trilhas).
  bool noContent = false;

  /// Carregamento lento (6 s) para ver o estado de loading.
  bool slow = false;

  /// Home sem trilha iniciada.
  bool emptyHome = false;

  /// Disponibilidade sem teoria / sem trilhas (abas e Home somem).
  bool noTheory = false;
  bool noTracks = false;

  final Set<String> _read = {
    for (final s in kSheetFixtures)
      if (s['is_read'] == true) s['id']! as String,
  };
  final Set<String> _fav = {
    for (final s in kSheetFixtures)
      if (s['is_favorite'] == true) s['id']! as String,
  };
  late final Map<String, List<TrackStep>> _steps = {
    for (final t in kTrackFixtures)
      t['slug']! as String: [
        for (final s in t['steps']! as List)
          trackStepFromJson(Map<String, dynamic>.from(s as Map)),
      ],
  };
  late final Set<String> _enrolled = {
    for (final t in kTrackFixtures)
      if (t['enrolled'] == true) t['slug']! as String,
  };

  Future<void> _delay() =>
      Future<void>.delayed(Duration(milliseconds: slow ? 6000 : 250));

  Map<String, Object?> _sheetJson(Map<String, Object?> f) {
    final loc = language().legalCode;
    final tr = (f['translations']! as Map)[loc] as Map?;
    return {
      ...f,
      if (tr != null) ...Map<String, Object?>.from(tr),
      'is_read': _read.contains(f['id']),
      'is_favorite': _fav.contains(f['id']),
      'requested_locale_served': loc == 'pt' || tr != null,
    };
  }

  @override
  Future<Result<List<TheorySheetSummary>>> listSheets({
    String? catalogNodeId,
    String? subject,
    TheoryKind? kind,
  }) async {
    await _delay();
    if (offline) return Error(NetworkFailure());
    if (serverError) return Error(ServerFailure());
    if (noContent) return const Success(<TheorySheetSummary>[]);
    return Success([
      for (final f in kSheetFixtures)
        if ((catalogNodeId == null || f['catalog_node_id'] == catalogNodeId) &&
            (subject == null || f['subject'] == subject) &&
            (kind == null || TheoryKind.fromWire(f['kind'] as String?) == kind))
          theorySummaryFromJson(_sheetJson(f)),
    ]);
  }

  @override
  Future<Result<TheorySheet>> getSheet(String slug) async {
    await _delay();
    if (offline) return Error(NetworkFailure());
    if (serverError) return Error(ServerFailure());
    for (final f in kSheetFixtures) {
      if (f['slug'] == slug) return Success(theorySheetFromJson(_sheetJson(f)));
    }
    return Error(ServerFailure());
  }

  @override
  Future<List<TheorySheetSummary>?> cachedSheets({
    String? catalogNodeId,
    String? subject,
  }) async => null;

  @override
  Future<TheorySheet?> cachedSheet(String slug) async => null;

  /// Fichas abertas e não lidas, com progresso de leitura (para "continuar").
  final Map<String, double> _opened = {};

  @override
  Future<Result<void>> touchSheet(String sheetId, {double? progress}) async {
    final old = _opened[sheetId] ?? 0;
    _opened[sheetId] = (progress ?? 0) > old ? progress! : old;
    return const Success(null);
  }

  @override
  Future<Result<void>> markSheetRead(String sheetId) async {
    _read.add(sheetId);
    return const Success(null);
  }

  @override
  Future<Result<void>> setSheetFavorite(
    String sheetId, {
    required bool value,
  }) async {
    value ? _fav.add(sheetId) : _fav.remove(sheetId);
    return const Success(null);
  }

  Map<String, Object?> _trackFixture(String slug) =>
      kTrackFixtures.firstWhere((t) => t['slug'] == slug);

  Map<String, Object?> _trackText(Map<String, Object?> t) {
    final loc = language().legalCode;
    final tr = (t['translations']! as Map)[loc] as Map?;
    return {
      'title': tr?['title'] ?? t['title'],
      'description': tr?['description'] ?? t['description'],
      'objectives': tr?['objectives'] ?? t['objectives'],
      'served': loc == 'pt' || tr != null,
    };
  }

  LearningTrackSummary _summary(Map<String, Object?> t) {
    final slug = t['slug']! as String;
    final steps = _steps[slug]!;
    final done = steps.where((s) => s.state == StepState.completed).length;
    // No servidor a conclusão é um marco; aqui basta "todas concluídas".
    final completed = _enrolled.contains(slug) && done >= steps.length;
    return trackSummaryFromJson({
      'id': t['id'],
      'slug': slug,
      'title': _trackText(t)['title'],
      'description': _trackText(t)['description'],
      'subjects': t['subjects'],
      'category': t['category'],
      'step_count': steps.length,
      'est_minutes': t['est_minutes'],
      'completed_steps': done,
      'enrolled': _enrolled.contains(slug),
      'completed': completed,
      'pending_new_steps': 0,
    });
  }

  TrackStep _localized(Map<String, Object?> t, TrackStep s) {
    final tr = (t['translations']! as Map)[language().legalCode] as Map?;
    final st = (tr?['steps'] as Map?)?['${s.position}'] as Map?;
    if (st == null) return s;
    return TrackStep(
      id: s.id,
      position: s.position,
      kind: s.kind,
      title: (st['title'] as String?) ?? s.title,
      objective: (st['objective'] as String?) ?? s.objective,
      state: s.state,
      nodeIds: s.nodeIds,
      sheetSlugs: s.sheetSlugs,
      theoryDone: s.theoryDone,
      practiceTarget: s.practiceTarget,
      practiceAnswered: s.practiceAnswered,
      practiceAvailable: s.practiceAvailable,
      estimatedMinutes: s.estimatedMinutes,
    );
  }

  @override
  Future<Result<List<LearningTrackSummary>>> listTracks({
    String? subject,
    bool allCategories = false,
  }) async {
    await _delay();
    if (offline) return Error(NetworkFailure());
    if (serverError) return Error(ServerFailure());
    if (noContent) return const Success(<LearningTrackSummary>[]);
    return Success([
      for (final t in kTrackFixtures)
        if (subject == null || (t['subjects']! as List).contains(subject))
          _summary(t),
    ]);
  }

  @override
  Future<Result<LearningTrackDetail>> getTrack(String slug) async {
    await _delay();
    if (offline) return Error(NetworkFailure());
    if (serverError) return Error(ServerFailure());
    final t = _trackFixture(slug);
    final text = _trackText(t);
    return Success(
      LearningTrackDetail(
        summary: _summary(t),
        objectives: [for (final o in text['objectives']! as List) o as String],
        steps: [for (final s in _steps[slug]!) _localized(t, s)],
        requestedLocaleServed: text['served']! as bool,
      ),
    );
  }

  @override
  Future<Result<void>> startTrack(String trackId) async {
    await _delay();
    _enrolled.add(trackId.replaceFirst('trk-', ''));
    return const Success(null);
  }

  @override
  Future<Result<TrackStep>> recordStepProgress(
    String stepId, {
    required String event,
  }) async {
    await _delay();
    if (offline) return Error(NetworkFailure());
    if (serverError) return Error(ServerFailure());
    final rule = ruleFailure;
    if (rule != null) return Error(rule);
    for (final slug in _steps.keys) {
      final list = _steps[slug]!;
      final i = list.indexWhere((s) => s.id == stepId);
      if (i < 0) continue;
      final s = list[i];
      final theory = s.theoryDone || event == 'theory_done';
      final target = s.practiceAvailable < s.practiceTarget
          ? s.practiceAvailable
          : s.practiceTarget;
      final answered = event == 'practice_done' ? target : s.practiceAnswered;
      final theoryOk = !s.hasTheory || theory;
      final practiceOk = !s.hasPractice || (target > 0 && answered >= target);
      final next = TrackStep(
        id: s.id,
        position: s.position,
        kind: s.kind,
        title: s.title,
        objective: s.objective,
        state: theoryOk && practiceOk
            ? StepState.completed
            : StepState.inProgress,
        nodeIds: s.nodeIds,
        sheetSlugs: s.sheetSlugs,
        theoryDone: theory,
        practiceTarget: s.practiceTarget,
        practiceAnswered: answered,
        practiceAvailable: s.practiceAvailable,
        estimatedMinutes: s.estimatedMinutes,
      );
      list[i] = next;
      _enrolled.add(slug);
      return Success(_localized(_trackFixture(slug), next));
    }
    return Error(ServerFailure());
  }

  @override
  Future<Result<String?>> nextPracticeNode(
    String stepId,
    List<String> nodeIds,
  ) async => Success(nodeIds.isEmpty ? null : nodeIds.first);

  @override
  Future<Result<ContinueLearning?>> continueLearning() async {
    await _delay();
    if (offline) return Error(NetworkFailure());
    if (serverError) return Error(ServerFailure());
    if (newSteps > 0) {
      final t = kTrackFixtures.first;
      final steps = _steps[t['slug']! as String]!;
      return Success(
        ContinueLearning(
          trackSlug: t['slug']! as String,
          trackTitle: _trackText(t)['title']! as String,
          stepTitle: _localized(t, steps.last).title,
          completedSteps: steps.length,
          stepCount: steps.length + newSteps,
          completed: true,
          pendingNewSteps: newSteps,
        ),
      );
    }
    if (!emptyHome) {
      final track = _continueTrack();
      if (track != null) return Success(track);
    }
    for (final id in _opened.keys.toList().reversed) {
      if (_read.contains(id)) continue;
      final f = kSheetFixtures.firstWhere((x) => x['id'] == id);
      final j = _sheetJson(f);
      return Success(
        continueLearningFromJson({
          'kind': 'sheet',
          'sheet_slug': j['slug'],
          'sheet_title': j['title'],
          'node_title': j['node_title'],
          'read_progress': _opened[id],
        }),
      );
    }
    return const Success(null);
  }

  /// Trilha concluída que ganhou [newSteps] etapas (Home "N etapas novas").
  int newSteps = 0;

  /// Recusa do servidor ao marcar etapa (`step_locked`, `theory_not_read`,
  /// `practice_not_reached`).
  String? ruleCode;

  LearningRuleFailure? get ruleFailure => switch (ruleCode) {
    null => null,
    final code => LearningRuleFailure(
      code,
      details: switch (code) {
        'step_locked' => 'missing_positions=1,2',
        'practice_not_reached' =>
          'answered=3;required=10;target=10;available=12',
        _ => null,
      },
    ),
  };

  /// Há cópia salva da disponibilidade (abas no primeiro frame).
  bool savedAvailability = false;

  @override
  String? availabilityScope() => 'preview';

  @override
  LearningAvailability? cachedAvailability() =>
      savedAvailability ? _availability() : null;

  @override
  Future<Result<LearningAvailability>> availability() async {
    await _delay();
    if (offline) return Error(NetworkFailure());
    if (serverError) return Error(ServerFailure());
    return Success(_availability());
  }

  LearningAvailability _availability() {
    final theory = noContent || noTheory
        ? <String>[]
        : ({for (final s in kSheetFixtures) s['subject']! as String}.toList()
            ..sort());
    final tracks = noContent || noTracks
        ? <String>[]
        : ({
            for (final t in kTrackFixtures)
              ...(t['subjects']! as List).cast<String>(),
          }.toList()..sort());
    return LearningAvailability(
      theorySubjects: theory,
      trackSubjects: tracks,
      hasTheory: theory.isNotEmpty,
      hasTracks: !(noContent || noTracks) && kTrackFixtures.isNotEmpty,
    );
  }

  ContinueLearning? _continueTrack() {
    for (final t in kTrackFixtures) {
      final slug = t['slug']! as String;
      final steps = _steps[slug]!;
      final done = steps.where((s) => s.state == StepState.completed).length;
      if (!_enrolled.contains(slug) || done >= steps.length) continue;
      final next = steps.firstWhere(
        (s) => s.state != StepState.completed && s.state != StepState.locked,
      );
      return ContinueLearning(
        trackSlug: slug,
        trackTitle: _trackText(t)['title']! as String,
        stepTitle: _localized(t, next).title,
        completedSteps: done,
        stepCount: steps.length,
        sheetSlug: next.hasTheory && !next.theoryDone
            ? next.sheetSlugs.first
            : null,
      );
    }
    return null;
  }
}
