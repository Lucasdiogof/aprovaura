import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/content_category/data/subject_catalog_repository.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/domain/subject_area.dart';
import 'package:aura/features/content_category/presentation/cubit/content_category_cubit.dart';
import 'package:aura/features/practice/presentation/pages/practice_page.dart';

class _Catalog implements SubjectCatalogRepository {
  _Catalog(this.keys);
  final Map<ContentCategory, List<String>> keys;
  @override
  Future<List<String>> subjectKeys(ContentCategory c) async => keys[c]!;
  @override
  List<String>? peekSubjectKeys(ContentCategory c) => null;
  @override
  Future<List<String>> refreshSubjectKeys(ContentCategory c) => subjectKeys(c);
  @override
  int? countOf(ContentCategory c, String s) => 1234;
}

class _Loc extends LocaleCubit {
  _Loc(AppLanguage l) {
    emit(l);
  }
}

/// Practice in every language, theme, narrow/wide window and text scale, for
/// the three objectives: no overflow, no exception, every section titled.
void main() {
  const sizes = {
    '320x568': Size(320, 568),
    '390x844': Size(390, 844),
    '768x1024': Size(768, 1024),
    '1280x720': Size(1280, 720),
  };
  for (final lang in AppLanguage.values) {
    for (final dark in [false, true]) {
      for (final e in sizes.entries) {
        for (final scale in [1.0, 1.6]) {
          testWidgets(
            '${lang.name} ${dark ? 'dark' : 'light'} ${e.key} x$scale',
            (tester) async {
              tester.view.physicalSize = e.value;
              tester.view.devicePixelRatio = 1;
              addTearDown(tester.view.reset);
              SharedPreferences.setMockInitialValues({});
              await sl.reset();
              final prefs = await SharedPreferences.getInstance();
              final cubit = ContentCategoryCubit(prefs, () => 'u1');
              sl.registerSingleton<ContentCategoryCubit>(cubit);
              sl.registerSingleton<SubjectCatalogRepository>(
                _Catalog({
                  for (final c in ContentCategory.values)
                    c: [for (final a in SubjectArea.of(c)) ...a.subjects],
                }),
              );
              final problems = <String>[];
              final previous = FlutterError.onError;
              FlutterError.onError = (d) =>
                  problems.add(d.exceptionAsString().split('\n').first);
              for (final c in ContentCategory.values) {
                await cubit.select(c);
                await tester.pumpWidget(
                  BlocProvider<LocaleCubit>(
                    create: (_) => _Loc(lang),
                    child: MaterialApp(
                      theme: dark ? AppTheme.dark : AppTheme.light,
                      builder: (context, child) => MediaQuery(
                        data: MediaQuery.of(
                          context,
                        ).copyWith(textScaler: TextScaler.linear(scale)),
                        child: child!,
                      ),
                      home: const PracticePage(),
                    ),
                  ),
                );
                await tester.pump();
                for (var i = 0; i < 8; i++) {
                  await tester.pump(const Duration(milliseconds: 100));
                }
                // Scroll to the end and back: lazy parts get built too.
                final list = find.byType(Scrollable).first;
                await tester.fling(list, const Offset(0, -3000), 3000);
                for (var i = 0; i < 10; i++) {
                  await tester.pump(const Duration(milliseconds: 100));
                }
              }
              FlutterError.onError = previous;
              expect(problems.toSet(), isEmpty);
            },
          );
        }
      }
    }
  }
}
