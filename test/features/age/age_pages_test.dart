import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/age/domain/age_repository.dart';
import 'package:aura/features/age/domain/age_status.dart';
import 'package:aura/features/age/presentation/age_cubit.dart';
import 'package:aura/features/age/presentation/pages/age_page.dart';
import 'package:aura/features/age/presentation/pages/guardian_portal_page.dart';
import 'package:aura/core/theme/app_theme.dart';
import '../../helpers/pump_app.dart';

class _AgeRepo implements AgeRepository {
  AgeError? result;
  DateTime? saved;
  int requests = 0;

  @override
  Future<AgeError?> setBirthDate(DateTime date) async {
    saved = date;
    return result;
  }

  @override
  Future<AgeError?> requestGuardian({
    required String email,
    required bool wantShare,
    required String lang,
  }) async {
    requests++;
    return result;
  }
}

class _Api implements GuardianPortalApi {
  GuardianView view = const GuardianView(
    state: 'pending',
    childName: 'Ana',
    childEmailMasked: 'a***@g***.com',
    needsUse: true,
    needsShare: true,
  );
  final calls = <String>[];

  @override
  Future<GuardianReply> status(String token) async => GuardianReply(view: view);

  @override
  Future<GuardianReply> decide(
    String token, {
    required bool use,
    required bool share,
    bool ai = false,
  }) async {
    calls.add('decide use=$use share=$share${ai ? ' ai=true' : ''}');
    view = GuardianView(
      state: 'granted',
      childName: 'Ana',
      needsUse: true,
      needsShare: true,
      useGranted: use,
      needsAi: view.needsAi,
      shareGranted: share,
      aiGranted: ai,
    );
    return GuardianReply(view: view);
  }

  @override
  Future<GuardianReply> setScope(
    String token, {
    required String scope,
    required bool granted,
  }) async {
    calls.add('scope $scope $granted');
    return GuardianReply(view: view);
  }

  @override
  Future<GuardianReply> delete(String token) async {
    calls.add('delete');
    return const GuardianReply();
  }
}

void tall(WidgetTester t) {
  t.view.physicalSize = const Size(800, 1800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  group('AgeCubit', () {
    test('salvar com sucesso avisa o AccessCubit; erro não', () async {
      final repo = _AgeRepo();
      var changed = 0;
      final c = AgeCubit(repo, onChanged: () async => changed++);
      await c.saveBirthDate(DateTime(2010, 5, 1));
      expect(changed, 1);
      repo.result = AgeError.needsSupport;
      await c.saveBirthDate(DateTime(2000, 5, 1));
      expect(changed, 1);
      expect(c.state.error, AgeError.needsSupport);
      await c.close();
    });
  });

  group('AgePage', () {
    Future<_AgeRepo> pump(WidgetTester t) async {
      tall(t);
      final repo = _AgeRepo();
      await t.pumpApp(
        AgePage(onSignOut: () {}, now: () => DateTime(2027, 1, 10)),
        providers: [
          BlocProvider<AgeCubit>(
            create: (_) => AgeCubit(repo, onChanged: () async {}),
          ),
        ],
      );
      return repo;
    }

    testWidgets(
      'sem valor inicial, sem dica de idade mínima, botão desligado',
      (t) async {
        await pump(t);
        final day = t.widget<DropdownButtonFormField<int>>(
          find.byKey(const Key('age-day')),
        );
        expect(day.initialValue, isNull);
        expect(find.text('Dia'), findsOneWidget);
        expect(find.text('Mês'), findsOneWidget);
        expect(find.text('Ano'), findsOneWidget);
        final all = t
            .widgetList<Text>(find.byType(Text))
            .map((w) => (w.data ?? '').toLowerCase())
            .join(' ');
        expect(
          RegExp(
            r'maior de|mínima|minimo|mínimo|\d+ anos|18|13|16',
          ).hasMatch(all),
          isFalse,
          reason: all,
        );
        expect(all.contains('responsável'), isTrue); // menores com autorização
        final button = find.widgetWithText(ElevatedButton, 'Continuar');
        expect(
          button.evaluate().isEmpty ||
              t.widget<ElevatedButton>(button).onPressed == null,
          isTrue,
        );
      },
    );

    testWidgets('data impossível (31/02) mostra erro e não salva', (t) async {
      final repo = await pump(t);
      Future<void> choose(String key, String label) async {
        await t.tap(find.byKey(Key(key)));
        await t.pumpAndSettle();
        await t.tap(find.text(label).last);
        await t.pumpAndSettle();
      }

      await choose('age-day', '31');
      await choose('age-month', 'fevereiro');
      await choose('age-year', '2010');
      await t.tap(find.text('Continuar'));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('age-error')), findsOneWidget);
      expect(repo.saved, isNull);
    });

    testWidgets('data válida chama set_my_birth_date', (t) async {
      final repo = await pump(t);
      Future<void> choose(String key, String label) async {
        await t.tap(find.byKey(Key(key)));
        await t.pumpAndSettle();
        await t.tap(find.text(label).last);
        await t.pumpAndSettle();
      }

      await choose('age-day', '15');
      await choose('age-month', 'março');
      await choose('age-year', '2012');
      await t.tap(find.text('Continuar'));
      await t.pumpAndSettle();
      expect(repo.saved, DateTime(2012, 3, 15));
    });
  });

  group('GuardianPortalPage', () {
    Future<_Api> pump(WidgetTester t) async {
      tall(t);
      final api = _Api();
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: GuardianPortalPage(
            token: 'tok',
            language: AppLanguage.portuguese,
            api: api,
          ),
        ),
      );
      await t.pumpAndSettle();
      return api;
    }

    VoidCallback? authorize(WidgetTester t) => t
        .widget<ElevatedButton>(
          find.descendant(
            of: find.byKey(const Key('guardian-authorize')),
            matching: find.byType(ElevatedButton),
          ),
        )
        .onPressed;

    testWidgets('declaração obrigatória habilita o botão', (t) async {
      final api = await pump(t);
      expect(find.textContaining('Ana'), findsWidgets);
      expect(authorize(t), isNull);
      await t.tap(find.byKey(const Key('guardian-use')));
      await t.pump();
      expect(authorize(t), isNull); // só o uso, sem declaração
      await t.tap(find.byKey(const Key('guardian-declaration')));
      await t.pump();
      expect(authorize(t), isNotNull);
      await t.ensureVisible(find.byKey(const Key('guardian-authorize')));
      await t.tap(find.byKey(const Key('guardian-authorize')));
      await t.pumpAndSettle();
      expect(api.calls, ['decide use=true share=false']);
      // depois de autorizado: cada escopo é revogável
      expect(find.byKey(const Key('guardian-scope-use')), findsOneWidget);
      expect(find.byKey(const Key('guardian-scope-share')), findsOneWidget);
    });

    testWidgets('sem needs_ai a caixa da IA não aparece', (t) async {
      await pump(t);
      expect(find.byKey(const Key('guardian-ai-box')), findsNothing);
    });

    testWidgets('needs_ai: caixa separada, desmarcada e opcional', (t) async {
      tall(t);
      final api = _Api()
        ..view = const GuardianView(
          state: 'pending',
          childName: 'Ana',
          needsUse: true,
          needsShare: true,
          needsAi: true,
        );
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: GuardianPortalPage(
            token: 'tok',
            language: AppLanguage.portuguese,
            api: api,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('IA de correção'), findsOneWidget);
      expect(find.textContaining('separada do uso'), findsOneWidget);
      expect(
        t.widget<CheckboxListTile>(find.byKey(const Key('guardian-ai'))).value,
        isFalse,
      );
      await t.tap(find.byKey(const Key('guardian-use')));
      await t.tap(find.byKey(const Key('guardian-declaration')));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('guardian-authorize')));
      await t.tap(find.byKey(const Key('guardian-authorize')));
      await t.pumpAndSettle();
      expect(api.calls, ['decide use=true share=false']); // IA não marcada = não enviada
      expect(find.byKey(const Key('guardian-scope-ai')), findsOneWidget);
    });

    testWidgets('needs_ai marcada vai como ai=true; revogar a IA usa set_scope', (t) async {
      tall(t);
      final api = _Api()
        ..view = const GuardianView(
          state: 'pending',
          needsUse: true,
          needsAi: true,
        );
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: GuardianPortalPage(
            token: 'tok',
            language: AppLanguage.english,
            api: api,
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('guardian-use')));
      await t.tap(find.byKey(const Key('guardian-ai')));
      await t.tap(find.byKey(const Key('guardian-declaration')));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('guardian-authorize')));
      await t.tap(find.byKey(const Key('guardian-authorize')));
      await t.pumpAndSettle();
      expect(api.calls, ['decide use=true share=false ai=true']);
      expect(find.text('AI marking'), findsOneWidget);
      await t.ensureVisible(find.byKey(const Key('guardian-scope-ai')));
      await t.tap(find.byKey(const Key('guardian-scope-ai')));
      await t.pumpAndSettle();
      expect(api.calls.last, 'scope ai false');
    });

    testWidgets('compartilhar é opção separada e não vem marcada', (t) async {
      await pump(t);
      final share = t.widget<CheckboxListTile>(
        find.byKey(const Key('guardian-share')),
      );
      expect(share.value, isFalse);
    });

    testWidgets('revogar e excluir (duas confirmações)', (t) async {
      tall(t);
      final api = _Api()
        ..view = const GuardianView(
          state: 'granted',
          needsUse: true,
          needsShare: true,
          useGranted: true,
        );
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: GuardianPortalPage(
            token: 'tok',
            language: AppLanguage.portuguese,
            api: api,
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const Key('guardian-scope-use')));
      await t.tap(find.byKey(const Key('guardian-scope-use')));
      await t.pumpAndSettle();
      expect(api.calls, ['scope use false']);

      await t.ensureVisible(find.byKey(const Key('guardian-delete')));
      await t.tap(find.byKey(const Key('guardian-delete')));
      await t.pumpAndSettle();
      await t.tap(find.text('Continuar'));
      await t.pumpAndSettle();
      expect(
        api.calls.contains('delete'),
        isFalse,
      ); // ainda falta a 2ª confirmação
      await t.tap(find.text('Excluir definitivamente'));
      await t.pumpAndSettle();
      expect(api.calls.last, 'delete');
      expect(find.textContaining('foi excluída'), findsOneWidget);
    });

    testWidgets('link inválido e vencido mostram só a mensagem', (t) async {
      final api = _Api()..view = const GuardianView(state: 'expired');
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: GuardianPortalPage(
            token: 'tok',
            language: AppLanguage.english,
            api: api,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('expired'), findsOneWidget);
      expect(find.byKey(const Key('guardian-authorize')), findsNothing);
    });
  });

  test('needs_ai/ai_granted entram no AgeStatus e no GuardianView', () {
    final st = AgeStatus.fromJson({'known': true, 'minor': true, 'needs_ai': true, 'ai_granted': true});
    expect(st.needsAi && st.aiGranted, isTrue);
    expect(AgeStatus.fromJson({'known': true}).needsAi, isFalse);
    final v = GuardianView.fromJson({'state': 'pending', 'needs_ai': true});
    expect(v.needsAi, isTrue);
    expect(v.aiGranted, isFalse);
  });

  test('token vem de ?t= ou do fragmento', () {
    expect(guardianTokenFrom(Uri.parse('/responsavel?t=abc'), ''), 'abc');
    expect(guardianTokenFrom(Uri.parse('/responsavel'), 't=xyz&a=1'), 'xyz');
    expect(guardianTokenFrom(Uri.parse('/responsavel'), ''), '');
    expect(
      guardianLanguage(Uri.parse('/responsavel?t=1&lang=es')),
      AppLanguage.spanish,
    );
  });
}
