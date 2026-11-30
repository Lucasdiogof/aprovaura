import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/partners/presentation/widgets/study_share_tile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeApi implements StudyShareApi {
  _FakeApi(this.state, {this.failLoad = false});
  StudyShareState state;
  bool failLoad;
  final calls = <bool>[];

  @override
  Future<StudyShareState> load() async {
    if (failLoad) throw Exception('rede');
    return state;
  }

  @override
  Future<void> set({required bool granted}) async {
    calls.add(granted);
    state = (granted: granted, eligible: state.eligible);
  }
}

Future<void> _pump(WidgetTester t, StudyShareApi api) async {
  await t.pumpWidget(
    BlocProvider(
      create: (_) => LocaleCubit(),
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: StudyShareTile(api: api)),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Switch _switch(WidgetTester t) => t.widget<Switch>(find.byType(Switch));

void main() {
  testWidgets(
    'não elegível: desligado e bloqueado; não pede data de nascimento nem declaração',
    (t) async {
      final api = _FakeApi((granted: false, eligible: false));
      await _pump(t, api);
      expect(_switch(t).value, isFalse);
      expect(_switch(t).onChanged, isNull);
      expect(find.byType(Checkbox), findsNothing);
      await t.tap(find.byType(Switch), warnIfMissed: false);
      await t.pumpAndSettle();
      expect(api.calls, isEmpty);
    },
  );

  testWidgets(
    'consentimento antigo sem elegibilidade não aparece como ligado',
    (t) async {
      await _pump(t, _FakeApi((granted: true, eligible: false)));
      expect(_switch(t).value, isFalse);
    },
  );

  testWidgets(
    'elegível: padrão desligado; autorizar exige confirmação e chama o servidor',
    (t) async {
      final api = _FakeApi((granted: false, eligible: true));
      await _pump(t, api);
      expect(_switch(t).value, isFalse);
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(api.calls, isEmpty);
      await t.tap(find.byType(TextButton).last); // Autorizar
      await t.pumpAndSettle();
      expect(api.calls, [true]);
      expect(_switch(t).value, isTrue);
    },
  );

  testWidgets('cancelar a confirmação não autoriza', (t) async {
    final api = _FakeApi((granted: false, eligible: true));
    await _pump(t, api);
    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    await t.tap(find.byType(TextButton).first); // Cancelar
    await t.pumpAndSettle();
    expect(api.calls, isEmpty);
    expect(_switch(t).value, isFalse);
  });

  testWidgets('revogar é imediato, sem diálogo', (t) async {
    final api = _FakeApi((granted: true, eligible: true));
    await _pump(t, api);
    expect(_switch(t).value, isTrue);
    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(api.calls, [false]);
    expect(_switch(t).value, isFalse);
  });

  testWidgets(
    'falha de rede: não assume elegibilidade e permite tentar de novo',
    (t) async {
      final api = _FakeApi((granted: false, eligible: true), failLoad: true);
      await _pump(t, api);
      expect(_switch(t).value, isFalse);
      api.failLoad = false;
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      expect(api.calls, isEmpty); // só recarrega
      expect(_switch(t).onChanged, isNotNull);
    },
  );
}
