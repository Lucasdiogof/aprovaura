import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/learning/data/learning_repository_impl.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';

/// Contrato app x banco com respostas REAIS do PostgREST (migration
/// 20270110000100 + fichas/trilhas reais importadas por apply_to_db.py), em
/// test/fixtures/learning/rpc. Cada fixture guarda a RPC, os parâmetros
/// enviados, o status e o corpo cru: o repositório real consome o corpo cru e
/// os parâmetros que ele envia são comparados com os capturados.

class _Fixture {
  _Fixture(this.name, Map<String, dynamic> e)
    : rpc = e['rpc'] as String,
      params = Map<String, dynamic>.from(e['params'] as Map),
      status = e['status'] as int,
      contentType = e['content_type'] as String?,
      raw = e['raw'] as String;

  factory _Fixture.load(String name) => _Fixture(
    name,
    jsonDecode(File('test/fixtures/learning/rpc/$name.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  final String name;
  final String rpc;
  final Map<String, dynamic> params;
  final int status;
  final String? contentType;
  final String raw;

  Object? get body => raw.isEmpty ? null : jsonDecode(raw);
  Map<String, dynamic> get map => Map<String, dynamic>.from(body! as Map);
  List<Map<String, dynamic>> get rows => [
    for (final r in body! as List) Map<String, dynamic>.from(r as Map),
  ];
}

class _Server {
  late HttpServer _http;
  final Map<String, _Fixture> fixtures = {};
  final List<(String, Map<String, dynamic>)> calls = [];

  Future<void> start() async {
    _http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _http.listen((req) async {
      final name = req.uri.pathSegments.last;
      final raw = await utf8.decoder.bind(req).join();
      calls.add((
        name,
        raw.isEmpty ? {} : jsonDecode(raw) as Map<String, dynamic>,
      ));
      final f = fixtures[name]!;
      req.response.statusCode = f.status;
      if (f.contentType != null) {
        req.response.headers.set('content-type', f.contentType!);
      }
      req.response.write(f.raw);
      await req.response.close();
    });
  }

  int get port => _http.port;
  Future<void> stop() => _http.close(force: true);
  Map<String, dynamic> last(String rpc) =>
      calls.lastWhere((c) => c.$1 == rpc).$2;
}

Future<SupabaseClient> _client(int port) async {
  String b(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final exp =
      DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/
      1000;
  const uid = '00000000-0000-4000-8000-0000000000a1';
  final token =
      '${b({'alg': 'HS256', 'typ': 'JWT'})}.${b({'sub': uid, 'exp': exp, 'role': 'authenticated'})}.sig';
  final c = SupabaseClient('http://127.0.0.1:$port', 'anon-key');
  await c.auth.recoverSession(
    jsonEncode({
      'access_token': token,
      'refresh_token': 'r',
      'token_type': 'bearer',
      'expires_in': 7200,
      'expires_at': exp,
      'user': {
        'id': uid,
        'aud': 'authenticated',
        'app_metadata': <String, Object?>{},
        'user_metadata': <String, Object?>{},
        'created_at': '2026-01-01T00:00:00Z',
      },
    }),
  );
  return c;
}

T _ok<T>(Result<T> r) {
  if (r is Error<T>) fail('esperava Success, veio ${r.failure}');
  return (r as Success<T>).data;
}

/// Campo que o JSON traz e o app não mapeia vira achado: só passam os
/// mapeados e os descartados de propósito (com motivo).
void _keys(Map<String, dynamic> j, Set<String> mapped, Set<String> ignored) =>
    expect(
      j.keys.toSet().difference({...mapped, ...ignored}),
      isEmpty,
      reason: 'campos do servidor sem destino no app',
    );

const _summaryKeys = {
  'id',
  'slug',
  'title',
  'kind',
  'level',
  'read_minutes',
  'catalog_node_id',
  'subject',
  'order_index',
  'is_read',
  'is_favorite',
  'node_title',
};

const _sheetKeys = {
  ..._summaryKeys,
  'body_md',
  'references',
  'reference_date',
  'expires_at',
  'previous_slug',
  'next_slug',
  'question_count',
  'requested_locale_served',
};

const _trackKeys = {
  'id',
  'slug',
  'title',
  'description',
  'subjects',
  'category',
  'step_count',
  'est_minutes',
  'completed_steps',
  'enrolled',
  'completed',
  'pending_new_steps',
};

const _stepKeys = {
  'id',
  'position',
  'kind',
  'title',
  'objective',
  'state',
  'node_ids',
  'sheet_slugs',
  'theory_done',
  'practice_target',
  'practice_answered',
  'practice_available',
  'practice_correct',
  'pass_pct',
  'est_minutes',
};

const _kinds = {
  'ficha': TheoryKind.ficha,
  'resumo': TheoryKind.resumo,
  'exemplo_resolvido': TheoryKind.exemploResolvido,
  'erros_comuns': TheoryKind.errosComuns,
};

const _stepKinds = {
  'theory': StepKind.theory,
  'practice': StepKind.practice,
  'mixed': StepKind.mixed,
  'review': StepKind.review,
  'assessment': StepKind.assessment,
  'mock': StepKind.mock,
};

const _states = {
  'not_started': StepState.notStarted,
  'in_progress': StepState.inProgress,
  'completed': StepState.completed,
  'locked': StepState.locked,
};

void _expectSummary(TheorySheetSummary s, Map<String, dynamic> j) {
  _keys(j, _summaryKeys, const {});
  expect(s.id, j['id']);
  expect(s.slug, j['slug']);
  expect(s.title, j['title']);
  expect(_kinds.containsKey(j['kind']), isTrue, reason: 'kind ${j['kind']}');
  expect(s.kind, _kinds[j['kind']]);
  expect(s.level, j['level']);
  expect(s.readMinutes, j['read_minutes']);
  expect(s.catalogNodeId, j['catalog_node_id']);
  expect(s.subject, j['subject']);
  expect(s.orderIndex, j['order_index']);
  expect(s.isRead, j['is_read']);
  expect(s.isFavorite, j['is_favorite']);
  expect(s.nodeTitle, j['node_title']);
}

void _expectSheet(TheorySheet s, Map<String, dynamic> j) {
  _keys(j, _sheetKeys, const {});
  _expectSummary(s.summary, {for (final k in _summaryKeys) k: j[k]});
  expect(s.bodyMd, j['body_md']);
  expect(s.bodyMd, isNotEmpty);
  expect(s.nodeTitle, j['node_title']);
  final refs = j['references'] as List;
  expect(s.references, hasLength(refs.length), reason: 'referência descartada');
  for (var i = 0; i < refs.length; i++) {
    final r = refs[i] as Map;
    expect(r.keys.toSet().difference({'source', 'citation', 'url'}), isEmpty);
    expect(s.references[i].source, r['source']);
    expect(s.references[i].citation, r['citation']);
    expect(s.references[i].url, r['url']);
  }
  DateTime? date(Object? v) => v == null ? null : DateTime.parse(v as String);
  expect(s.referenceDate, date(j['reference_date']));
  expect(s.expiresAt, date(j['expires_at']));
  expect(s.previousSlug, j['previous_slug']);
  expect(s.nextSlug, j['next_slug']);
  expect(s.questionCount, j['question_count']);
  expect(s.requestedLocaleServed, j['requested_locale_served']);
}

void _expectTrack(LearningTrackSummary t, Map<String, dynamic> j) {
  // Conclusão vem do servidor; o app não deriva de completedSteps.
  _keys(j, _trackKeys, const {});
  expect(t.id, j['id']);
  expect(t.slug, j['slug']);
  expect(t.title, j['title']);
  expect(t.description, j['description']);
  expect(t.subjects, j['subjects']);
  expect(t.category, j['category']);
  expect(t.stepCount, j['step_count']);
  expect(t.estimatedMinutes, j['est_minutes']);
  expect(t.completedSteps, j['completed_steps']);
  expect(t.enrolled, j['enrolled']);
  expect(t.completed, j['completed']);
  expect(t.pendingNewSteps, j['pending_new_steps']);
}

void _expectStep(TrackStep s, Map<String, dynamic> j) {
  // 'unlocked' já vem refletido em state ('locked' quando não liberada).
  _keys(j, _stepKeys, const {'unlocked'});
  expect(s.id, j['id']);
  expect(s.position, j['position']);
  expect(
    _stepKinds.containsKey(j['kind']),
    isTrue,
    reason: 'kind ${j['kind']}',
  );
  expect(s.kind, _stepKinds[j['kind']]);
  expect(s.title, j['title']);
  expect(s.objective, j['objective']);
  expect(
    _states.containsKey(j['state']),
    isTrue,
    reason: 'state ${j['state']}',
  );
  expect(s.state, _states[j['state']]);
  if (j['unlocked'] == false) {
    expect(s.state, anyOf(StepState.locked, StepState.completed));
  }
  expect(s.nodeIds, j['node_ids']);
  expect(s.sheetSlugs, j['sheet_slugs']);
  expect(s.theoryDone, j['theory_done']);
  expect(s.practiceTarget, j['practice_target']);
  expect(s.practiceAnswered, j['practice_answered']);
  expect(s.practiceAvailable, j['practice_available']);
  expect(s.estimatedMinutes, j['est_minutes']);
}

void _expectDetail(LearningTrackDetail d, Map<String, dynamic> j) {
  _keys(j, const {
    'summary',
    'objectives',
    'steps',
    'requested_locale_served',
  }, const {});
  _expectTrack(d.summary, Map<String, dynamic>.from(j['summary'] as Map));
  expect(d.objectives, j['objectives']);
  expect(d.requestedLocaleServed, j['requested_locale_served']);
  final steps = j['steps'] as List;
  expect(d.steps, hasLength(steps.length));
  expect(d.steps, hasLength(d.summary.stepCount));
  for (var i = 0; i < steps.length; i++) {
    _expectStep(d.steps[i], Map<String, dynamic>.from(steps[i] as Map));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late _Server server;
  late LearningRepositoryImpl repo;
  late LocaleCubit locale;
  ContentCategory? category;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    category = null;
    server = _Server();
    await server.start();
    locale = LocaleCubit();
    repo = LearningRepositoryImpl(
      await _client(server.port),
      locale,
      OfflineCache(await SharedPreferences.getInstance()),
      categorySource: () => category,
    );
  });
  tearDown(() => server.stop());

  /// Põe a fixture no servidor e ajusta idioma/objetivo aos parâmetros dela.
  Future<_Fixture> serve(String name) async {
    final f = _Fixture.load(name);
    server.fixtures[f.rpc] = f;
    await locale.setLanguage(switch (f.params['p_locale']) {
      'en' => AppLanguage.english,
      'es' => AppLanguage.spanish,
      _ => AppLanguage.portuguese,
    });
    category = ContentCategory.fromDb(f.params['p_category'] as String?);
    return f;
  }

  void sentExactly(_Fixture f) => expect(server.last(f.rpc), f.params);

  group('list_theory_sheets', () {
    for (final name in [
      'list_theory_sheets__pt-BR__todas',
      'list_theory_sheets__en__enem_materia_ficha',
      'list_theory_sheets__es__concurso_no',
      'list_theory_sheets__pt-BR__vazia',
    ]) {
      test(name, () async {
        final f = await serve(name);
        final list = _ok(
          await repo.listSheets(
            catalogNodeId: f.params['p_catalog_node_id'] as String?,
            subject: f.params['p_subject'] as String?,
            kind: f.params['p_kind'] == null
                ? null
                : _kinds[f.params['p_kind']],
          ),
        );
        sentExactly(f);
        final rows = f.rows;
        expect(list, hasLength(rows.length), reason: 'linha descartada');
        for (var i = 0; i < rows.length; i++) {
          _expectSummary(list[i], rows[i]);
        }
      });
    }

    test('valores reais: tipos, idioma e marcas do aluno', () async {
      final all = _Fixture.load('list_theory_sheets__pt-BR__todas').rows;
      expect(all.map((r) => r['kind']).toSet(), containsAll(['ficha']));
      expect(all.where((r) => r['is_read'] == true), hasLength(1));
      expect(all.where((r) => r['is_favorite'] == true), hasLength(1));
      final en = _Fixture.load('list_theory_sheets__en__enem_materia_ficha');
      final translated = en.rows.firstWhere((r) => r['is_read'] == true);
      expect(translated['title'], startsWith('Personal budget'));
      expect(translated['node_title'], 'Personal budget');
      // sem tradução: título pt-BR (a lista não sinaliza o fallback)
      expect(
        en.rows.where((r) => r['is_read'] != true).single['title'],
        startsWith('Infla'),
      );
    });
  });

  group('get_theory_sheet', () {
    for (final name in [
      'get_theory_sheet__en__traduzida',
      'get_theory_sheet__es__fallback_enem',
      'get_theory_sheet__pt-BR__vizinha',
      'get_theory_sheet__pt-BR__vizinhas_validade',
      'get_theory_sheet__en__expira',
    ]) {
      test(name, () async {
        final f = await serve(name);
        final sheet = _ok(await repo.getSheet(f.params['p_slug'] as String));
        sentExactly(f);
        _expectSheet(sheet, f.map);
      });
    }

    test('idioma servido e contagem de questões reais', () async {
      final en = _Fixture.load('get_theory_sheet__en__traduzida').map;
      expect(en['requested_locale_served'], isTrue);
      expect(en['is_read'], isTrue);
      expect(en['is_favorite'], isTrue);
      final es = _Fixture.load('get_theory_sheet__es__fallback_enem').map;
      expect(es['requested_locale_served'], isFalse);
      expect(es['question_count'], 10); // 8 enem + 2 sem categoria
      final viz = _Fixture.load('get_theory_sheet__pt-BR__vizinhas_validade');
      expect(viz.map['previous_slug'], isNotNull);
      expect(
        _Fixture.load('get_theory_sheet__en__expira').map['expires_at'],
        isNotNull,
      );
    });

    test('inexistente: null do servidor vira ServerFailure', () async {
      final f = await serve('get_theory_sheet__inexistente');
      expect(f.raw, 'null');
      final r = await repo.getSheet('nao-existe');
      expect((r as Error).failure, isA<ServerFailure>());
    });
  });

  group('trilhas', () {
    for (final name in [
      'list_learning_tracks__pt-BR__antes',
      'list_learning_tracks__pt-BR__depois',
      'list_learning_tracks__es__enem',
      'list_learning_tracks__pt-BR__concluida_etapas_novas',
    ]) {
      test(name, () async {
        final f = await serve(name);
        final list = _ok(
          await repo.listTracks(subject: f.params['p_subject'] as String?),
        );
        sentExactly(f);
        expect(list, hasLength(f.rows.length));
        for (var i = 0; i < list.length; i++) {
          _expectTrack(list[i], f.rows[i]);
        }
      });
    }

    for (final name in [
      'get_learning_track__pt-BR__matriculada',
      'get_learning_track__en__enem',
      'get_learning_track__es__nao_matriculada',
    ]) {
      test(name, () async {
        final f = await serve(name);
        final d = _ok(await repo.getTrack(f.params['p_slug'] as String));
        sentExactly(f);
        _expectDetail(d, f.map);
      });
    }

    test('estados reais de etapa, bloqueio e prática por objetivo', () async {
      final f = await serve('get_learning_track__en__enem');
      final d = _ok(await repo.getTrack('educacao-financeira-pessoal'));
      expect(d.summary.enrolled, isTrue);
      expect(d.summary.completedSteps, 1);
      expect(d.summary.inProgress, isTrue);
      expect(d.steps.take(4).map((s) => s.state), [
        StepState.completed,
        StepState.inProgress,
        StepState.locked,
        StepState.notStarted,
      ]);
      expect(d.steps[0].practiceAvailable, 10);
      expect(d.steps[0].practiceAnswered, 10);
      expect(d.steps[1].hasTheory, isTrue);
      expect(d.steps[3].practiceUnavailable, isTrue);
      expect(d.nextStep?.position, 2);
      expect(d.steps[0].title, startsWith('Budgeting'));
      expect(f.map['requested_locale_served'], isTrue);
      final pt = _Fixture.load('get_learning_track__pt-BR__matriculada');
      // sem objetivo: conta todas as questões (12 = 8 enem + 2 legado + 2 concurso)
      expect(((pt.map['steps'] as List)[0] as Map)['practice_available'], 12);
    });

    test(
      'concluída com etapas novas: selo mantido, não em andamento',
      () async {
        await serve('list_learning_tracks__pt-BR__concluida_etapas_novas');
        final t = _ok(await repo.listTracks()).first;
        expect(t.completed, isTrue);
        expect(t.pendingNewSteps, 1);
        expect(t.completedSteps, 9);
        expect(t.stepCount, 10);
        expect(t.inProgress, isFalse);
      },
    );

    test('conclusão não é derivada das etapas', () async {
      await serve('list_learning_tracks__pt-BR__depois');
      final f = _Fixture.load('list_learning_tracks__pt-BR__depois');
      final row = Map<String, dynamic>.from(f.rows.first)
        ..['completed_steps'] = f.rows.first['step_count'];
      server.fixtures['list_learning_tracks'] = _Fixture(f.name, {
        'rpc': f.rpc,
        'params': f.params,
        'status': 200,
        'content_type': f.contentType,
        'raw': jsonEncode([row]),
      });
      final t = _ok(await repo.listTracks()).single;
      expect(t.completedSteps, t.stepCount);
      expect(t.completed, isFalse);
    });

    test('inexistente: null vira UnexpectedFailure (parse)', () async {
      await serve('get_learning_track__inexistente');
      final r = await repo.getTrack('nao-existe');
      expect((r as Error).failure, isA<UnexpectedFailure>());
    });
  });

  group('record_track_step_progress', () {
    for (final name in [
      'record_track_step_progress__theory_done__en_enem',
      'record_track_step_progress__practice_done__completa',
    ]) {
      test(name, () async {
        final f = await serve(name);
        final step = _ok(
          await repo.recordStepProgress(
            f.params['p_step_id'] as String,
            event: f.params['p_event'] as String,
          ),
        );
        sentExactly(f);
        _expectStep(step, f.map);
      });
    }

    test('etapa devolvida bate com a da trilha no mesmo idioma/objetivo', () {
      final rec = _Fixture.load(
        'record_track_step_progress__theory_done__en_enem',
      ).map;
      final detail = _Fixture.load('get_learning_track__en__enem').map;
      final same = ((detail['steps'] as List)[0] as Map);
      expect(rec['title'], same['title']);
      expect(rec['practice_available'], same['practice_available']);
      // O que o app enviava antes (sem p_locale/p_category): título pt-BR e
      // prática sem filtro de objetivo, diferente da etapa exibida.
      final old = _Fixture.load(
        'record_track_step_progress__theory_done__parametros_do_app',
      );
      expect(old.params.keys, unorderedEquals(['p_step_id', 'p_event']));
      expect(old.map['title'], isNot(rec['title']));
      expect(old.map['practice_available'], 12);
      expect(rec['practice_available'], 10);
    });

    Future<LearningRuleFailure> refused(String name, int status) async {
      final f = await serve(name);
      expect(f.status, status);
      expect(f.map['code'], 'PT$status');
      final r = await repo.recordStepProgress(
        f.params['p_step_id'] as String,
        event: f.params['p_event'] as String,
      );
      sentExactly(f);
      final failure = (r as Error).failure;
      expect(failure, isA<LearningRuleFailure>());
      return failure as LearningRuleFailure;
    }

    test('locked: PT409 step_locked com posições faltantes', () async {
      final f = await refused('record_track_step_progress__locked', 409);
      expect(f.code, 'step_locked');
      expect(f.details, 'missing_positions=1,2');
      expect(f.intList('missing_positions'), [1, 2]);
    });

    test('prática não atingida: PT422 practice_not_reached', () async {
      final f = await refused(
        'record_track_step_progress__practice_nao_atingida',
        422,
      );
      expect(f.code, 'practice_not_reached');
      expect(f.intField('answered'), 3);
      expect(f.intField('required'), 10);
      // com p_category enem a prática conta só enem + legado (10), não as 12
      expect(f.intField('available'), 10);
    });
  });

  test('admin: publicar trilha incompleta = PT409 track_incomplete', () {
    final f = _Fixture.load('admin_set_learning_track_status__incompleta');
    expect(f.status, 409);
    expect(f.map['code'], 'PT409');
    expect(f.map['message'], 'track_incomplete');
    expect(
      f.map['details'],
      startsWith('slug=educacao-financeira-pessoal;missing_theory_positions='),
    );
  });

  group('escritas void (HTTP 204, corpo vazio)', () {
    test('start/touch/mark/favorite: Success e parâmetros exatos', () async {
      Future<void> check(
        String name,
        Future<Result<void>> Function() run,
      ) async {
        final f = await serve(name);
        expect(f.status, 204);
        expect(f.raw, isEmpty);
        _ok(await run());
        sentExactly(f);
      }

      String id(String name) {
        final p = _Fixture.load(name).params;
        return (p['p_sheet_id'] ?? p['p_track_id']) as String;
      }

      await check(
        'start_learning_track',
        () => repo.startTrack(id('start_learning_track')),
      );
      await check(
        'touch_theory_sheet__progresso',
        () =>
            repo.touchSheet(id('touch_theory_sheet__progresso'), progress: 0.4),
      );
      await check(
        'touch_theory_sheet__sem_progresso',
        () => repo.touchSheet(id('touch_theory_sheet__sem_progresso')),
      );
      await check(
        'mark_theory_read',
        () => repo.markSheetRead(id('mark_theory_read')),
      );
      await check(
        'set_theory_favorite__true',
        () =>
            repo.setSheetFavorite(id('set_theory_favorite__true'), value: true),
      );
      await check(
        'set_theory_favorite__false_noop',
        () => repo.setSheetFavorite(
          id('set_theory_favorite__false_noop'),
          value: false,
        ),
      );
    });
  });

  group('get_continue_learning', () {
    test('track: todos os campos da trilha', () async {
      for (final name in [
        'get_continue_learning__track_ficha_aberta',
        'get_continue_learning__track_en',
      ]) {
        final f = await serve(name);
        final c = _ok(await repo.continueLearning())!;
        sentExactly(f);
        final j = f.map;
        // last_activity_at só ordena no servidor; a Home não usa.
        _keys(
          j,
          const {
            'kind',
            'track_slug',
            'track_title',
            'step_title',
            'completed_steps',
            'step_count',
            'sheet_slug',
            'completed',
            'pending_new_steps',
          },
          const {'last_activity_at'},
        );
        expect(c.kind, ContinueKind.track);
        expect(c.trackSlug, j['track_slug']);
        expect(c.trackTitle, j['track_title']);
        expect(
          c.stepTitle,
          (j['step_title'] as String).replaceFirst(
            RegExp(
              r'\s*[:\-–—]\s*(teoria e prática|theory and practice|teoría y práctica)\s*$',
              caseSensitive: false,
            ),
            '',
          ),
        );
        expect(c.completedSteps, j['completed_steps']);
        expect(c.stepCount, j['step_count']);
        expect(c.sheetSlug, j['sheet_slug']);
        expect(c.completed, j['completed']);
        expect(c.pendingNewSteps, j['pending_new_steps']);
        expect(c.readProgress, 0);
      }
    });

    test('track concluída com etapas novas volta ao continuar', () async {
      final f = await serve(
        'get_continue_learning__track_concluida_etapas_novas',
      );
      final c = _ok(await repo.continueLearning())!;
      sentExactly(f);
      expect(c.kind, ContinueKind.track);
      expect(c.completed, isTrue);
      expect(c.pendingNewSteps, 1);
      expect(c.completedSteps, 9);
    });

    test('sheet: ficha aberta e não lida, com read_progress', () async {
      for (final name in [
        'get_continue_learning__sheet',
        'get_continue_learning__sheet_categoria',
      ]) {
        final f = await serve(name);
        final c = _ok(await repo.continueLearning())!;
        sentExactly(f);
        final j = f.map;
        // subject/last_opened_at não têm destino na entidade.
        _keys(
          j,
          const {
            'kind',
            'sheet_slug',
            'sheet_title',
            'node_title',
            'read_progress',
          },
          const {'subject', 'last_opened_at'},
        );
        expect(f.raw, contains('"read_progress": 0.250'));
        expect(c.kind, ContinueKind.sheet);
        expect(c.sheetSlug, j['sheet_slug']);
        expect(c.stepTitle, j['sheet_title']);
        expect(c.trackTitle, j['node_title']);
        expect(c.readProgress, 0.25);
        expect(c.trackSlug, '');
        expect(c.stepCount, 0);
      }
    });

    test('null: nada a continuar', () async {
      final f = await serve('get_continue_learning__null');
      expect(f.raw, 'null');
      expect(_ok(await repo.continueLearning()), isNull);
      sentExactly(f);
    });
  });

  group('get_learning_availability', () {
    test('com dados: listas e flags, sem p_locale', () async {
      final f = await serve('get_learning_availability__enem');
      final a = _ok(await repo.availability());
      sentExactly(f);
      final j = f.map;
      _keys(j, const {
        'theory_subjects',
        'track_subjects',
        'has_theory',
        'has_tracks',
      }, const {});
      expect(a.theorySubjects, j['theory_subjects']);
      expect(a.trackSubjects, j['track_subjects']);
      expect(a.hasTheory, isTrue);
      expect(a.hasTracks, isTrue);
    });

    test('vazia: nada publicado', () async {
      final f = await serve('get_learning_availability__vazia');
      final a = _ok(await repo.availability());
      sentExactly(f);
      expect(a.theorySubjects, isEmpty);
      expect(a.trackSubjects, isEmpty);
      expect(a.hasTheory, isFalse);
      expect(a.hasTracks, isFalse);
    });

    test('sem acesso: PT402 vira PremiumRequiredFailure', () async {
      final f = await serve('get_learning_availability__sem_acesso');
      // o gate real (db-pre-request) manda details em JSON e hint
      expect(f.map['code'], 'PT402');
      expect(
        jsonDecode(f.map['details'] as String),
        containsPair('code', 'premium_required'),
      );
      final r = await repo.availability();
      sentExactly(f);
      expect((r as Error).failure, isA<PremiumRequiredFailure>());
    });

    test('offline usa a última cópia da conta', () async {
      await serve('get_learning_availability__enem');
      _ok(await repo.availability());
      await server.stop();
      final a = _ok(await repo.availability());
      expect(a.hasTracks, isTrue);
      await server.start();
    });
  });
}
