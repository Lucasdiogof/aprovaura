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

/// PostgREST de mentira: o repositório real roda contra ele (sem mock do cliente).
class _Server {
  late HttpServer _http;
  int status = 200;
  Object? body;
  final Map<String, Object?> bodies = {};
  final Map<String, int> statuses = {};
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
      req.response.statusCode = statuses[name] ?? status;
      req.response.headers.contentType = ContentType.json;
      req.response.write(
        jsonEncode(bodies.containsKey(name) ? bodies[name] : body),
      );
      await req.response.close();
    });
  }

  int get port => _http.port;
  Future<void> stop() => _http.close(force: true);
  Map<String, dynamic> last(String name) =>
      calls.lastWhere((c) => c.$1 == name).$2;
}

Future<SupabaseClient> _client(int port) async {
  String b(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final exp =
      DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/
      1000;
  final token =
      '${b({'alg': 'HS256', 'typ': 'JWT'})}.${b({'sub': 'u-1', 'exp': exp, 'role': 'authenticated'})}.sig';
  final c = SupabaseClient('http://127.0.0.1:$port', 'anon-key');
  await c.auth.recoverSession(
    jsonEncode({
      'access_token': token,
      'refresh_token': 'r',
      'token_type': 'bearer',
      'expires_in': 7200,
      'expires_at': exp,
      'user': {
        'id': 'u-1',
        'aud': 'authenticated',
        'app_metadata': <String, Object?>{},
        'user_metadata': <String, Object?>{},
        'created_at': '2026-01-01T00:00:00Z',
      },
    }),
  );
  return c;
}

const _row = {
  'id': 's1',
  'slug': 'funcoes',
  'title': 'Funções',
  'kind': 'exemplo_resolvido',
  'level': 'basico',
  'read_minutes': 6,
  'catalog_node_id': 'n1',
  'subject': 'matematica',
  'order_index': 2,
  'is_read': true,
  'is_favorite': false,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null; // o binding de teste bloqueia HTTP real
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
    await locale.setLanguage(AppLanguage.english);
    repo = LearningRepositoryImpl(
      await _client(server.port),
      locale,
      OfflineCache(await SharedPreferences.getInstance()),
      categorySource: () => category,
    );
  });
  tearDown(() => server.stop());

  group('teoria: JSON', () {
    test(
      'lista mapeia campos, tolera ausentes e ignora linha malformada',
      () async {
        category = ContentCategory.enem;
        server.bodies['list_theory_sheets'] = [
          _row,
          {'id': 's2', 'slug': 'x', 'title': 'Mínima'},
          {'slug': 'sem-id', 'title': 'Quebrada'},
        ];
        final r = await repo.listSheets(
          catalogNodeId: 'n1',
          kind: TheoryKind.resumo,
        );
        final list = (r as Success<List<TheorySheetSummary>>).data;
        expect(list.map((s) => s.slug), ['funcoes', 'x']);
        expect(list[0].kind, TheoryKind.exemploResolvido);
        expect(list[0].isRead, isTrue);
        expect(list[0].readMinutes, 6);
        expect(list[1].kind, TheoryKind.ficha);
        expect(list[1].subject, '');
        expect(list[1].isFavorite, isFalse);
        final sent = server.last('list_theory_sheets');
        expect(sent['p_locale'], 'en');
        expect(sent['p_category'], 'enem');
        expect(sent['p_catalog_node_id'], 'n1');
        expect(sent['p_kind'], 'resumo');
      },
    );

    test('ficha: referências, datas, vizinhas e fallback de idioma', () async {
      server.bodies['get_theory_sheet'] = {
        ..._row,
        'node_title': 'Funções',
        'body_md': '## Oi',
        'references': [
          {'source': 'MEC', 'citation': 'BNCC', 'url': 'https://x.gov.br'},
          {'citation': 'sem fonte'},
        ],
        'reference_date': '2026-01-02',
        'expires_at': 'lixo',
        'previous_slug': 'a',
        'next_slug': null,
        'question_count': 12,
        'requested_locale_served': false,
      };
      final sheet =
          (await repo.getSheet('funcoes') as Success<TheorySheet>).data;
      expect(sheet.requestedLocaleServed, isFalse);
      expect(sheet.references.single.source, 'MEC');
      expect(sheet.references.single.url, 'https://x.gov.br');
      expect(sheet.referenceDate, DateTime.parse('2026-01-02'));
      expect(sheet.expiresAt, isNull);
      expect(sheet.previousSlug, 'a');
      expect(sheet.nextSlug, isNull);
      expect(sheet.questionCount, 12);
    });

    test('ficha sem requested_locale_served assume idioma atendido', () async {
      server.bodies['get_theory_sheet'] = {..._row, 'body_md': 'x'};
      final sheet =
          (await repo.getSheet('funcoes') as Success<TheorySheet>).data;
      expect(sheet.requestedLocaleServed, isTrue);
      expect(sheet.nodeTitle, '');
      expect(sheet.references, isEmpty);
    });
  });

  group('teoria: cache e offline', () {
    test(
      'sem conexão: Error de conexão, e a cópia salva fica disponível',
      () async {
        server.bodies['list_theory_sheets'] = [_row];
        server.bodies['get_theory_sheet'] = {
          ..._row,
          'body_md': '## Corpo',
          'is_favorite': true,
        };
        await repo.listSheets(catalogNodeId: 'n1');
        await repo.getSheet('funcoes');
        await server.stop();

        final r = await repo.listSheets(catalogNodeId: 'n1');
        expect(r, isA<Error<List<TheorySheetSummary>>>());
        expect(isConnectionFailure((r as Error).failure), isTrue);

        final cached = await repo.cachedSheets(catalogNodeId: 'n1');
        expect(cached!.single.slug, 'funcoes');
        final sheet = await repo.cachedSheet('funcoes');
        expect(sheet!.bodyMd, '## Corpo');
        expect(sheet.summary.isFavorite, isTrue);
      },
    );

    test('lista vazia não é gravada', () async {
      server.bodies['list_theory_sheets'] = <Object>[];
      final r = await repo.listSheets(catalogNodeId: 'n1');
      expect((r as Success<List<TheorySheetSummary>>).data, isEmpty);
      expect(await repo.cachedSheets(catalogNodeId: 'n1'), isNull);
    });

    test('favoritar e marcar lida refletem na cópia salva', () async {
      server.bodies['list_theory_sheets'] = [
        {..._row, 'is_read': false},
      ];
      await repo.listSheets(catalogNodeId: 'n1');
      expect(
        await repo.setSheetFavorite('s1', value: true),
        isA<Success<void>>(),
      );
      expect(await repo.markSheetRead('s1'), isA<Success<void>>());
      expect(server.last('set_theory_favorite'), {
        'p_sheet_id': 's1',
        'p_value': true,
      });
      final s = (await repo.cachedSheets(catalogNodeId: 'n1'))!.single;
      expect(s.isFavorite, isTrue);
      expect(s.isRead, isTrue);
    });

    test('falha de escrita não altera a cópia salva', () async {
      server.bodies['list_theory_sheets'] = [_row];
      await repo.listSheets(catalogNodeId: 'n1');
      server.statuses['set_theory_favorite'] = 500;
      server.bodies['set_theory_favorite'] = {'code': 'XX000', 'message': 'x'};
      final r = await repo.setSheetFavorite('s1', value: true);
      expect(r, isA<Error<void>>());
      expect(
        (await repo.cachedSheets(catalogNodeId: 'n1'))!.single.isFavorite,
        isFalse,
      );
    });
  });

  group('RPC ausente no remoto', () {
    test('falha controlada, sem exceção', () async {
      category = ContentCategory.enem;
      server.status = 404;
      server.body = {
        'code': 'PGRST202',
        'message': 'Could not find the function',
      };
      expect(await repo.listSheets(), isA<Error<List<TheorySheetSummary>>>());
      expect(await repo.getSheet('x'), isA<Error<TheorySheet>>());
      expect(await repo.listTracks(), isA<Error<List<LearningTrackSummary>>>());
      expect(await repo.getTrack('x'), isA<Error<LearningTrackDetail>>());
      expect(await repo.startTrack('t'), isA<Error<void>>());
      expect(await repo.continueLearning(), isA<Error<ContinueLearning?>>());
    });

    test('402 vira PremiumRequiredFailure', () async {
      server.status = 402;
      server.body = {'code': 'PT402', 'message': 'premium'};
      final r = await repo.getSheet('x');
      expect((r as Error).failure, isA<PremiumRequiredFailure>());
    });
  });

  group('trilhas', () {
    final detailJson = {
      'summary': {
        'id': 't1',
        'slug': 'enem-mat',
        'title': 'Matemática ENEM',
        'subjects': ['matematica'],
        'category': 'enem',
        'step_count': 2,
        'completed_steps': 1,
        'enrolled': true,
      },
      'objectives': ['Dominar funções', 7],
      'requested_locale_served': false,
      'steps': [
        {
          'id': 'st1',
          'position': 1,
          'kind': 'theory',
          'title': 'Ler',
          'state': 'completed',
          'node_ids': ['n1'],
          'sheet_slugs': ['funcoes'],
          'theory_done': true,
        },
        {
          'id': 'st2',
          'position': 2,
          'kind': 'surpresa',
          'title': 'Praticar',
          'state': 'in_progress',
          'practice_target': 10,
          'practice_answered': 3,
          'practice_available': 0,
          'est_minutes': 15,
        },
      ],
    };

    test('lista mapeia e calcula progresso', () async {
      server.bodies['list_learning_tracks'] = [
        {
          'id': 't1',
          'slug': 'a',
          'title': 'A',
          'step_count': 4,
          'completed_steps': 1,
          'enrolled': true,
        },
        {'id': 't2', 'slug': 'b', 'title': 'B'},
      ];
      final list =
          (await repo.listTracks(subject: 'matematica')
                  as Success<List<LearningTrackSummary>>)
              .data;
      expect(list[0].progress, 0.25);
      expect(list[0].inProgress, isTrue);
      expect(list[1].stepCount, 0);
      expect(list[1].subjects, isEmpty);
      expect(list[1].progress, 0);
      expect(server.last('list_learning_tracks')['p_subject'], 'matematica');
    });

    test('detalhe: etapas, estados, tipo desconhecido e idioma', () async {
      server.bodies['get_learning_track'] = detailJson;
      final d =
          (await repo.getTrack('enem-mat') as Success<LearningTrackDetail>)
              .data;
      expect(d.requestedLocaleServed, isFalse);
      expect(d.objectives, ['Dominar funções']);
      expect(d.steps[0].state, StepState.completed);
      expect(d.steps[0].hasTheory, isTrue);
      expect(d.steps[1].kind, StepKind.mixed);
      expect(d.steps[1].practiceUnavailable, isTrue);
      expect(d.nextStep!.id, 'st2');
      expect(server.last('get_learning_track')['p_slug'], 'enem-mat');
    });

    test('sem conexão devolve a última cópia da conta', () async {
      server.bodies['get_learning_track'] = detailJson;
      await repo.getTrack('enem-mat');
      await server.stop();
      final r = await repo.getTrack('enem-mat');
      expect((r as Success<LearningTrackDetail>).data.summary.slug, 'enem-mat');
      expect(await repo.getTrack('outra'), isA<Error<LearningTrackDetail>>());
    });

    test('registrar progresso devolve a etapa; falha vira Error', () async {
      server.bodies['record_track_step_progress'] =
          (detailJson['steps']! as List)[1];
      final r = await repo.recordStepProgress('st2', event: 'practice_done');
      expect((r as Success<TrackStep>).data.practiceTarget, 10);
      expect(server.last('record_track_step_progress'), {
        'p_step_id': 'st2',
        'p_event': 'practice_done',
        'p_locale': 'en',
      });
      server.statuses['record_track_step_progress'] = 500;
      server.bodies['record_track_step_progress'] = {
        'code': 'P0001',
        'message': 'x',
      };
      expect(
        await repo.recordStepProgress('st2', event: 'practice_done'),
        isA<Error<TrackStep>>(),
      );
    });

    test(
      'próximo tópico de prática: id, nulo (tudo respondido) e falha',
      () async {
        server.bodies['next_practice_node'] = {
          'step_id': 'st2',
          'node_id': 'n2',
          'remaining_nodes': 2,
          'nodes': <Object>[],
        };
        final r = await repo.nextPracticeNode('st2', ['n1', 'n2']);
        expect((r as Success<String?>).data, 'n2');
        expect(server.last('next_practice_node')['p_step_id'], 'st2');
        server.bodies['next_practice_node'] = {
          'step_id': 'st2',
          'node_id': null,
          'remaining_nodes': 0,
          'nodes': <Object>[],
        };
        expect(
          ((await repo.nextPracticeNode('st2', ['n1', 'n2']))
                  as Success<String?>)
              .data,
          isNull,
        );
        // servidor sem a função / offline: rodízio, nunca preso no primeiro
        server.statuses['next_practice_node'] = 404;
        server.bodies['next_practice_node'] = {
          'code': 'PGRST202',
          'message': 'x',
        };
        final nodes = ['n1', 'n2', 'n3'];
        final seen = <String?>[
          for (var i = 0; i < 4; i++)
            ((await repo.nextPracticeNode('st2', nodes)) as Success<String?>)
                .data,
        ];
        expect(seen, ['n1', 'n2', 'n3', 'n1']);
        await server.stop();
        expect(
          ((await repo.nextPracticeNode('st2', nodes)) as Success<String?>)
              .data,
          'n2',
        );
      },
    );

    test('continuar: objeto, null e campos ausentes', () async {
      server.bodies['get_continue_learning'] = null;
      expect(
        (await repo.continueLearning() as Success<ContinueLearning?>).data,
        isNull,
      );
      server.bodies['get_continue_learning'] = {
        'track_slug': 'a',
        'track_title': 'A',
        'step_count': 5,
      };
      final c =
          (await repo.continueLearning() as Success<ContinueLearning?>).data!;
      expect(c.stepTitle, '');
      expect(c.completedSteps, 0);
      expect(c.sheetSlug, isNull);
      expect(c.kind, ContinueKind.track);
    });

    test('continuar ficha aberta sem trilha (kind=sheet)', () async {
      server.bodies['get_continue_learning'] = {
        'kind': 'sheet',
        'sheet_slug': 'juros',
        'sheet_title': 'Juros compostos',
        'node_title': 'Juros',
        'read_progress': 0.4,
      };
      final c =
          (await repo.continueLearning() as Success<ContinueLearning?>).data!;
      expect(c.kind, ContinueKind.sheet);
      expect(c.sheetSlug, 'juros');
      expect(c.stepTitle, 'Juros compostos');
      expect(c.trackTitle, 'Juros');
      expect(c.readProgress, 0.4);
      expect(c.trackSlug, isEmpty);
    });
  });
}
