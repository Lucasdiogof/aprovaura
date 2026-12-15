import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';

// Mapeamento manual dos JSON das RPCs (docs/learning/CONTRATOS.md). Campos
// opcionais ausentes viram padrões; id/slug/title ausentes lançam FormatException.

String _req(Map<String, dynamic> m, String k) {
  final v = m[k];
  if (v is String && v.isNotEmpty) return v;
  throw FormatException('campo obrigatório ausente: $k');
}

String? _str(Map<String, dynamic> m, String k) {
  final v = m[k];
  return v is String && v.isNotEmpty ? v : null;
}

int _int(Map<String, dynamic> m, String k, [int fallback = 0]) {
  final v = m[k];
  return v is num ? v.toInt() : fallback;
}

int? _intOrNull(Map<String, dynamic> m, String k) {
  final v = m[k];
  return v is num ? v.toInt() : null;
}

bool _bool(Map<String, dynamic> m, String k) => m[k] == true;

List<String> _strings(Object? v) => v is List
    ? [
        for (final e in v)
          if (e is String) e,
      ]
    : const [];

Map<String, dynamic> _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : const {};

String theoryKindToWire(TheoryKind k) => switch (k) {
  TheoryKind.ficha => 'ficha',
  TheoryKind.resumo => 'resumo',
  TheoryKind.exemploResolvido => 'exemplo_resolvido',
  TheoryKind.errosComuns => 'erros_comuns',
};

StepState stepStateFromWire(String? v) => switch (v) {
  'in_progress' => StepState.inProgress,
  'completed' => StepState.completed,
  'locked' => StepState.locked,
  _ => StepState.notStarted,
};

TheorySheetSummary theorySummaryFromJson(Map<String, dynamic> j) =>
    TheorySheetSummary(
      id: _req(j, 'id'),
      slug: _req(j, 'slug'),
      title: _req(j, 'title'),
      kind: TheoryKind.fromWire(_str(j, 'kind')),
      catalogNodeId: _str(j, 'catalog_node_id') ?? '',
      subject: _str(j, 'subject') ?? '',
      readMinutes: _int(j, 'read_minutes'),
      orderIndex: _int(j, 'order_index'),
      level: _str(j, 'level'),
      nodeTitle: _str(j, 'node_title'),
      isRead: _bool(j, 'is_read'),
      isFavorite: _bool(j, 'is_favorite'),
    );

TheorySheet theorySheetFromJson(Map<String, dynamic> j) {
  final refs = j['references'];
  return TheorySheet(
    summary: theorySummaryFromJson(j),
    bodyMd: _str(j, 'body_md') ?? '',
    nodeTitle: _str(j, 'node_title') ?? '',
    references: [
      if (refs is List)
        for (final r in refs)
          if (r is Map && r['source'] is String)
            TheoryReference(
              source: r['source'] as String,
              citation: _str(_map(r), 'citation'),
              url: _str(_map(r), 'url'),
            ),
    ],
    referenceDate: DateTime.tryParse(_str(j, 'reference_date') ?? ''),
    expiresAt: DateTime.tryParse(_str(j, 'expires_at') ?? ''),
    previousSlug: _str(j, 'previous_slug'),
    nextSlug: _str(j, 'next_slug'),
    questionCount: _int(j, 'question_count'),
    requestedLocaleServed: j['requested_locale_served'] != false,
  );
}

LearningTrackSummary trackSummaryFromJson(Map<String, dynamic> j) =>
    LearningTrackSummary(
      id: _req(j, 'id'),
      slug: _req(j, 'slug'),
      title: _req(j, 'title'),
      description: _str(j, 'description'),
      subjects: _strings(j['subjects']),
      stepCount: _int(j, 'step_count'),
      estimatedMinutes: _intOrNull(j, 'est_minutes'),
      completedSteps: _int(j, 'completed_steps'),
      enrolled: _bool(j, 'enrolled'),
      completed: _bool(j, 'completed'),
      pendingNewSteps: _int(j, 'pending_new_steps'),
      category: _str(j, 'category'),
    );

TrackStep trackStepFromJson(Map<String, dynamic> j) => TrackStep(
  id: _req(j, 'id'),
  position: _int(j, 'position'),
  kind: StepKind.fromWire(_str(j, 'kind')),
  title: _str(j, 'title') ?? '',
  objective: _str(j, 'objective'),
  state: stepStateFromWire(_str(j, 'state')),
  nodeIds: _strings(j['node_ids']),
  sheetSlugs: _strings(j['sheet_slugs']),
  theoryDone: _bool(j, 'theory_done'),
  practiceTarget: _int(j, 'practice_target'),
  practiceAnswered: _int(j, 'practice_answered'),
  practiceAvailable: _int(j, 'practice_available'),
  practiceCorrect: _int(j, 'practice_correct'),
  passPct: _intOrNull(j, 'pass_pct'),
  estimatedMinutes: _intOrNull(j, 'est_minutes'),
);

LearningTrackDetail trackDetailFromJson(Map<String, dynamic> j) {
  final steps = j['steps'];
  return LearningTrackDetail(
    summary: trackSummaryFromJson(_map(j['summary'])),
    objectives: _strings(j['objectives']),
    steps: [
      if (steps is List)
        for (final s in steps)
          if (s is Map) trackStepFromJson(Map<String, dynamic>.from(s)),
    ],
    requestedLocaleServed: j['requested_locale_served'] != false,
  );
}

ContinueLearning continueLearningFromJson(Map<String, dynamic> j) {
  if (_str(j, 'kind') == 'sheet') {
    return ContinueLearning(
      kind: ContinueKind.sheet,
      readProgress: ((j['read_progress'] as num?)?.toDouble() ?? 0).clamp(
        0.0,
        1.0,
      ),
      trackSlug: '',
      trackTitle: _str(j, 'node_title') ?? '',
      stepTitle: _req(j, 'sheet_title'),
      completedSteps: 0,
      stepCount: 0,
      sheetSlug: _req(j, 'sheet_slug'),
    );
  }
  return ContinueLearning(
    trackSlug: _req(j, 'track_slug'),
    trackTitle: _req(j, 'track_title'),
    stepTitle: TrackStep.stripModeSuffix(_str(j, 'step_title') ?? ''),
    completedSteps: _int(j, 'completed_steps'),
    stepCount: _int(j, 'step_count'),
    sheetSlug: _str(j, 'sheet_slug'),
    completed: _bool(j, 'completed'),
    pendingNewSteps: _int(j, 'pending_new_steps'),
  );
}

LearningAvailability availabilityFromJson(Map<String, dynamic> j) =>
    LearningAvailability(
      theorySubjects: _strings(j['theory_subjects']),
      trackSubjects: _strings(j['track_subjects']),
      hasTheory: _bool(j, 'has_theory'),
      hasTracks: _bool(j, 'has_tracks'),
    );
