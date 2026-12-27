import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/domain/subject_area.dart';
import 'package:aura/features/subjects/data/server_subjects_loader.dart';
import 'package:aura/features/subjects/domain/entities/server_subject.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/features/subjects/domain/entities/subject_icons.dart';
import 'package:aura/features/subjects/presentation/subject_style.dart';

class _Http extends http.BaseClient {
  bool offline = false;
  bool missing = false;
  int calls = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    calls++;
    if (offline) throw http.ClientException('offline');
    final locale =
        (jsonDecode((request as http.Request).body) as Map)['p_locale'];
    final body = missing
        ? {'code': 'PGRST202', 'message': 'no'}
        : [
            {
              'code': 'farmacia',
              'area': 'saude',
              'icon': 'medication',
              'color': '#112233',
              'order_index': 1,
              'name': {
                'pt-BR': 'Farmácia',
                'en': 'Pharmacy',
                'es': 'Farmacia',
              }[locale],
              'description': 'desc $locale',
            },
            // Unknown icon, color and area: still drawn, under "Outras".
            {
              'code': 'astronautica',
              'area': 'espaco',
              'icon': 'rocket_do_futuro',
              'color': 'azul',
              'name': 'Astronáutica',
            },
            {'code': 'sem_nome', 'name': null},
            'lixo',
          ];
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      missing ? 404 : 200,
      headers: {'content-type': 'application/json; charset=utf-8'},
      request: request,
    );
  }
}

void main() {
  late _Http net;
  late OfflineCache cache;

  ServerSubjectsLoader loader() => ServerSubjectsLoader(
    SupabaseClient(
      'http://localhost:1',
      'anon',
      httpClient: net,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    ),
    cache,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    cache = OfflineCache(await SharedPreferences.getInstance());
    net = _Http();
    serverSubjects.clear();
  });
  tearDown(serverSubjects.clear);

  void expectFarmacia() {
    final s = subjectStyle('farmacia', AppLanguage.english);
    expect(s.label, 'Pharmacy');
    expect(s.icon, Icons.medication_outlined);
    expect(s.color, const Color(0xFF112233));
    expect(subjectStyle('farmacia', AppLanguage.portuguese).label, 'Farmácia');
  }

  test(
    'a new subject gets name, icon, color and area from the server',
    () async {
      await loader().load();
      expectFarmacia();
      const keys = ['dir_penal', 'farmacia', 'astronautica'];
      for (final c in [ContentCategory.concurso, ContentCategory.enade]) {
        expect(SubjectArea.filter(c, keys, 'saude'), ['farmacia']);
        expect(SubjectArea.filter(c, keys, SubjectArea.otherId), [
          'astronautica',
        ]);
      }
    },
  );

  test('unknown icon, color and area, and bad rows, are harmless', () async {
    await loader().load();
    final s = subjectStyle('astronautica', AppLanguage.spanish);
    expect(s.label, 'Astronáutica');
    expect(s.icon, Icons.bookmark_outline_rounded);
    expect(serverSubject('sem_nome'), isNull);
    expect(subjectStyle('sem_nome', AppLanguage.portuguese).label, 'Sem nome');
  });

  test('offline in the next session: the saved copy answers', () async {
    await loader().load();
    serverSubjects.clear();
    net.offline = true;
    await loader().load();
    expectFarmacia();
  });

  test('older database: keeps what the app ships, asks once', () async {
    net.missing = true;
    final l = loader();
    await l.load();
    await l.load();
    expect(net.calls, AppLanguage.values.length);
    expect(
      subjectStyle('dir_penal', AppLanguage.english).label,
      const DynamicSubject('dir_penal').label(AppLanguage.english),
    );
    expect(
      subjectStyle('dir_penal', AppLanguage.english).label,
      isNot('dir_penal'),
    );
  });

  test('built-in subjects keep their identity and no key repeats', () async {
    serverSubjects[AppLanguage.portuguese] = {
      'matematica': (
        area: 'x',
        icon: 'eco',
        color: '#000000',
        name: 'Outra',
        description: null,
      ),
    };
    final s = subjectStyle('matematica', AppLanguage.portuguese);
    expect(s.label, 'Matemática');
    expect(s.color, Subject.matematica.accentColor);
    final known = knownSubjectKeys(AppLanguage.portuguese);
    expect(known.toSet(), hasLength(known.length));
  });

  test('order: built-in first, then by name without accents, each once', () {
    expect(
      sortedSubjectKeys([
        'zootecnia',
        'fisica',
        'informatica',
        'matematica',
        'etica_empresarial',
        'fisica',
      ], AppLanguage.portuguese),
      ['matematica', 'fisica', 'etica_empresarial', 'informatica', 'zootecnia'],
    );
  });

  test('every icon and area the F14 migration publishes is known here', () {
    final sql = File(
      'supabase/migrations/20270120000200_f14_catalog_subjects.sql',
    ).readAsStringSync();
    final rows = RegExp(
      r"^\s*\('(\w+)', '(\w+)', '(\w+)', '#[0-9A-F]{6}', \d+\)",
      multiLine: true,
    ).allMatches(sql).toList();
    expect(rows, hasLength(120));
    for (final r in rows) {
      expect(subjectIcon(r[3]), isNotNull, reason: r[0]);
      expect(
        SubjectArea.byId(ContentCategory.enade, r[2]),
        isNotNull,
        reason: r[0],
      );
    }
  });

  test('no area claims the same subject twice', () {
    for (final c in ContentCategory.values) {
      final all = [for (final a in SubjectArea.of(c)) ...a.subjects];
      expect(all.toSet(), hasLength(all.length), reason: c.name);
    }
  });
}
