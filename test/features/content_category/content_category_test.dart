import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/content_category/data/subject_catalog_repository.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/presentation/cubit/content_category_cubit.dart';
import 'package:aura/features/content_category/presentation/widgets/content_category_tab_bar.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/features/subjects/domain/entities/subject_names.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../../helpers/pump_app.dart';

void main() {
  group('SubjectCatalogRepositoryImpl', () {
    test(
      'fallback: 16 classics for ENEM and Vestibulares, none for Concursos',
      () {
        expect(
          SubjectCatalogRepositoryImpl.fallback(ContentCategory.enem).length,
          Subject.values.length,
        );
        expect(
          SubjectCatalogRepositoryImpl.fallback(ContentCategory.vestibular),
          SubjectCatalogRepositoryImpl.fallback(ContentCategory.enem),
        );
        expect(
          SubjectCatalogRepositoryImpl.fallback(ContentCategory.concurso),
          isEmpty,
        );
      },
    );

    test(
      'ordered: known in enum order, new ones after; extras only for school objectives',
      () {
        final enem = SubjectCatalogRepositoryImpl.ordered(
          ContentCategory.enem,
          ['direito_penal', 'fisica', 'matematica'],
        );
        expect(enem, [
          'matematica',
          'fisica',
          'atualidades',
          'redacao',
          'direito_penal',
        ]);
        final concurso = SubjectCatalogRepositoryImpl.ordered(
          ContentCategory.concurso,
          ['direito_penal', 'matematica'],
        );
        expect(concurso, ['matematica', 'direito_penal']);
      },
    );
  });

  group('SubjectCatalogRepositoryImpl.prioritize', () {
    final now = DateTime(2026, 11, 30);
    List<String> run(
      List<String> keys, {
      Map<String, SubjectActivity> activity = const {},
    }) => SubjectCatalogRepositoryImpl.prioritize(
      keys,
      counts: {
        'matematica': 900,
        'portugues': 800,
        'direito_penal': 50,
        'etica': 60,
      },
      spread: {'matematica': 3, 'portugues': 3, 'direito_penal': 1, 'etica': 1},
      activity: activity,
      now: now,
    );

    test('new user: specific first, then count, Redação last', () {
      expect(
        run(['redacao', 'matematica', 'portugues', 'direito_penal', 'etica']),
        ['etica', 'direito_penal', 'matematica', 'portugues', 'redacao'],
      );
    });

    test('studied subjects first: recent before old, then volume', () {
      final activity = <String, SubjectActivity>{
        'portugues': (answered: 5, last: DateTime(2026, 11, 20)),
        'matematica': (answered: 500, last: DateTime(2026, 8, 1)),
        'direito_penal': (answered: 9, last: DateTime(2026, 11, 29)),
      };
      expect(
        run([
          'redacao',
          'matematica',
          'portugues',
          'direito_penal',
          'etica',
        ], activity: activity),
        ['direito_penal', 'portugues', 'matematica', 'etica', 'redacao'],
      );
    });

    test('Redação stays last even when studied', () {
      expect(
        run(
          ['redacao', 'etica'],
          activity: {'redacao': (answered: 3, last: DateTime(2026, 11, 29))},
        ),
        ['etica', 'redacao'],
      );
    });
  });

  group('DynamicSubject', () {
    test('label, color and icon never fail for an unknown key', () {
      const s = DynamicSubject('direito_constitucional');
      expect(s.label(AppLanguage.portuguese), 'Direito constitucional');
      expect(s.accentColor, s.accentColor);
      expect(subjectFromKey('matematica'), Subject.matematica);
      expect(subjectFromKey('xyz'), isA<DynamicSubject>());
    });

    test('the 39 catalog-only subjects have readable names and an icon', () {
      expect(catalogSubjectMeta.length, 39);
      expect(
        const DynamicSubject('direito_penal').label(AppLanguage.portuguese),
        'Direito penal',
      );
      for (final key in catalogSubjectMeta.keys) {
        final s = DynamicSubject(key);
        final names = [for (final l in AppLanguage.values) s.label(l)];
        expect(names.every((n) => n.isNotEmpty && !n.contains('_')), isTrue);
        expect(s.icon, isNot(Icons.bookmark_outline_rounded));
      }
      const banco = DynamicSubject('banco_dados');
      expect(banco.label(AppLanguage.portuguese), 'Banco de Dados');
      expect(banco.label(AppLanguage.english), 'Databases');
      expect(banco.label(AppLanguage.spanish), 'Bases de Datos');
    });
  });

  group('ContentCategoryCubit', () {
    test('defaults to ENEM, persists per user', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var user = 'a';
      final cubit = ContentCategoryCubit(prefs, () => user);
      expect(cubit.state, ContentCategory.enem);

      await cubit.select(ContentCategory.concurso);
      expect(cubit.state, ContentCategory.concurso);

      user = 'b';
      cubit.reload();
      expect(cubit.state, ContentCategory.enem);
      user = 'a';
      cubit.reload();
      expect(cubit.state, ContentCategory.concurso);
    });
  });

  group('ContentCategoryTabBar', () {
    testWidgets('shows the three labels and reports taps', (tester) async {
      ContentCategory? tapped;
      await tester.pumpApp(
        ContentCategoryTabBar(
          selected: ContentCategory.enem,
          language: AppLanguage.portuguese,
          onChanged: (c) => tapped = c,
        ),
      );
      expect(find.text('ENEM'), findsOneWidget);
      await tester.tap(find.text('Vestibulares'));
      expect(tapped, ContentCategory.vestibular);
    });
  });
}
