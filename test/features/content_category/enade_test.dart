import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/features/content_category/data/subject_catalog_repository.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/presentation/cubit/content_category_cubit.dart';
import 'package:aura/features/content_category/presentation/widgets/content_category_tab_bar.dart';
import 'package:aura/features/flashcards/l10n/flashcard_strings.dart';
import 'package:aura/features/learning/l10n/trails_strings.dart';
import 'package:aura/features/mock_exam/data/mock_exam_repository_impl.dart';
import 'package:aura/features/profile/domain/entities/goal.dart';
import 'package:aura/features/questions/data/question_repository_impl.dart';

import '../../helpers/pump_app.dart';

class _Http extends http.BaseClient {
  final categories = <Object?>[];
  Object body = <dynamic>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final raw = (request as http.Request).body;
    final params = raw.isEmpty ? null : jsonDecode(raw);
    categories.add(params is Map ? params['p_category'] : null);
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      200,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Http net;
  late SupabaseClient client;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    net = _Http();
    client = SupabaseClient(
      'http://localhost:1',
      'anon',
      httpClient: net,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });

  test('a category this build does not know never breaks anything', () async {
    expect(ContentCategory.fromDb('enade'), ContentCategory.enade);
    expect(ContentCategory.fromDb('residencia'), isNull);
    expect(Goal.fromName('residencia'), isNull);
    await prefs.setString('content_category.u', 'residencia');
    expect(ContentCategoryCubit(prefs, () => 'u').state, ContentCategory.enem);

    net.body = {
      'version': 1,
      'subjects': {
        'enem': [
          {'subject': 'fisica', 'count': 4},
        ],
        'residencia': [
          {'subject': 'medicina', 'count': 9},
        ],
      },
      'activity': <String, dynamic>{},
    };
    final repo = SubjectCatalogRepositoryImpl(client, OfflineCache(prefs));
    final enem = await repo.subjectKeys(ContentCategory.enem);
    expect(enem, contains('fisica'));
    expect(enem, isNot(contains('medicina')));
  });

  test('ENADE never borrows subjects from the school objectives', () async {
    expect(
      SubjectCatalogRepositoryImpl.fallback(ContentCategory.enade),
      isEmpty,
    );
    net.body = {
      'version': 1,
      'subjects': {
        'enem': [
          {'subject': 'fisica', 'count': 4},
        ],
        'enade': [
          {'subject': 'medicina', 'count': 253},
        ],
      },
      'activity': <String, dynamic>{},
    };
    final repo = SubjectCatalogRepositoryImpl(client, OfflineCache(prefs));
    expect(await repo.subjectKeys(ContentCategory.enade), ['medicina']);
    expect(
      await repo.subjectKeys(ContentCategory.enem),
      isNot(contains('medicina')),
    );
  });

  test('questions and mock exams ask only for the chosen category', () async {
    final cubit = ContentCategoryCubit(prefs, () => 'u');
    ContentCategory? current() => cubit.state;
    final locale = LocaleCubit();
    final questions = QuestionRepositoryImpl(
      client,
      locale,
      OfflineCache(prefs),
      categorySource: current,
    );
    final exams = MockExamRepositoryImpl(
      client,
      locale,
      ConnectionMonitor(client),
      categorySource: current,
    );
    for (final c in [ContentCategory.enem, ContentCategory.enade]) {
      await cubit.select(c);
      net.categories.clear();
      await questions.getQuestions('n');
      await questions.getQuestionPage('n');
      await exams.getAvailability();
      expect(net.categories, [c.dbValue, c.dbValue, c.dbValue]);
    }
  });

  test('ENADE texts exist in the three languages', () {
    for (final l in AppLanguage.values) {
      expect(ContentCategory.enade.label(l), 'ENADE');
      expect(Goal.enade.label(l), 'ENADE');
      expect(TrailsStrings(l).categoryLabel('enade'), 'ENADE');
      expect(FlashcardStrings(l).categoryBlurb('enade'), contains('ENADE'));
    }
  });

  for (final language in AppLanguage.values) {
    for (final width in [280.0, 350.0, 700.0]) {
      testWidgets('tab bar ${language.name} at $width', (tester) async {
        ContentCategory? tapped;
        await tester.pumpApp(
          Center(
            child: SizedBox(
              width: width,
              child: ContentCategoryTabBar(
                selected: ContentCategory.enem,
                language: language,
                onChanged: (c) => tapped = c,
              ),
            ),
          ),
        );
        // Two rows where four labels side by side would shrink.
        final sameRow =
            tester.getCenter(find.text('ENEM')).dy ==
            tester.getCenter(find.text('ENADE')).dy;
        expect(sameRow, width > 440);
        await tester.tap(find.text('ENADE'));
        expect(tapped, ContentCategory.enade);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
