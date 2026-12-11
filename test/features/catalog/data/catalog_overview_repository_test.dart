import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/catalog/data/catalog_repository_impl.dart';
import 'package:aura/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:aura/features/content_category/domain/content_category.dart';

class _Http extends http.BaseClient {
  int status = 200;
  Object body = <dynamic>[];
  final requests = <http.BaseRequest>[];
  final bodies = <String>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    if (request is http.Request) bodies.add(request.body);
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      status,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Http net;
  late OfflineCache cache;
  late CatalogRepositoryImpl repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    net = _Http();
    cache = OfflineCache(await SharedPreferences.getInstance());
    final client = SupabaseClient(
      'http://localhost:1',
      'anon',
      httpClient: net,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    repo = CatalogRepositoryImpl(
      client,
      LocaleCubit(),
      cache,
      categorySource: () => ContentCategory.enem,
    );
  });

  test('maps children and progress from one row set; sends category', () async {
    net.body = [
      {
        'id': 'a',
        'title': 'A',
        'description': null,
        'icon': 'x',
        'total': 10,
        'completed': 4,
      },
      {
        'id': 'b',
        'title': 'B',
        'description': 'd',
        'icon': null,
        'total': 0,
        'completed': 0,
      },
    ];
    final r = await repo.getOverview(subject: 'matematica');
    final data = (r! as Success<CatalogOverview>).data;
    expect(data.nodes.map((n) => n.id), ['a', 'b']);
    expect(data.progress['a']!.completed, 4);
    expect(data.progress['a']!.total, 10);
    expect(
      net.requests.single.url.pathSegments.last,
      'catalog_children_overview',
    );
    expect(jsonDecode(net.bodies.single)['p_category'], 'enem');
  });

  test(
    'the public cache keeps the node fields only, never the progress',
    () async {
      net.body = [
        {
          'id': 'a',
          'title': 'A',
          'description': null,
          'icon': null,
          'total': 10,
          'completed': 4,
        },
      ];
      await repo.getOverview(subject: 'matematica');
      final cached = await repo.cachedChildren(subject: 'matematica');
      expect(cached!.single.id, 'a');
      final raw = jsonEncode(
        cache.read(
          cache.publicKey(
            'catalog.${LocaleCubit().state.databaseLocale}.matematica.root.all.enem',
          ),
        ),
      );
      expect(raw.contains('completed'), isFalse);
      expect(raw.contains('total'), isFalse);
    },
  );

  test(
    'function not deployed (PGRST202): null once, then no more requests',
    () async {
      net
        ..status = 404
        ..body = {'code': 'PGRST202', 'message': 'nope'};
      expect(await repo.getOverview(subject: 'm'), isNull);
      expect(await repo.getOverview(subject: 'm'), isNull);
      expect(net.requests.length, 1);
    },
  );

  test('other server errors are an Error, not a silent fallback', () async {
    net
      ..status = 500
      ..body = {'code': 'XX000', 'message': 'boom'};
    expect(await repo.getOverview(subject: 'm'), isA<Error<CatalogOverview>>());
  });
}
