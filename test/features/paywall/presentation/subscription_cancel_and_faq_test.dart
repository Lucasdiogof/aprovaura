import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';
import 'package:aura/features/access/domain/repositories/access_repository.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/auth/domain/entities/public_app_config.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/features/payments/domain/payments.dart';
import 'package:aura/features/payments/presentation/cubit/payments_cubit.dart';
import 'package:aura/features/paywall/presentation/pages/my_subscription_page.dart';
import 'package:aura/features/paywall/presentation/widgets/how_it_works_sheet.dart';
import 'package:aura/features/paywall/presentation/widgets/paywall_common.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';

class _Fail extends Failure {
  const _Fail() : super('x');
}

class _AccessRepo implements AccessRepository {
  @override
  Future<Result<AccessStatus>> refresh() async => const Success(
    AccessStatus(enforced: true, allowed: true, sources: ['web']),
  );
  @override
  Future<AccessContext> loadContext() async => const AccessContext();
  @override
  Future<bool?> loadSignupPending() async => false;
  @override
  Future<List<PendingLegal>?> loadPendingLegal() async => const [];
  @override
  Future<bool> acceptLegal(List<PendingLegal> docs, String platform) async =>
      true;
  @override
  Future<void> clear() async {}
}

class _PayRepo implements PaymentsRepository {
  _PayRepo(this.provider, this.overviewNow);
  final PayProvider provider;
  SubscriptionInfo overviewNow;
  bool cancelOk = true;
  bool historyOk = true;
  bool restoreOk = true;
  int cancels = 0;

  @override
  PayProvider get nativeProvider => provider;
  @override
  Future<Result<PurchaseConfig>> config() async =>
      const Success(PurchaseConfig());
  @override
  Future<Result<SubscriptionOverview>> overview() async =>
      Success(SubscriptionOverview(subscriptions: [overviewNow]));
  @override
  Future<Result<List<PaymentRecord>>> history() async =>
      historyOk ? const Success([]) : const Error(_Fail());
  @override
  Future<Result<List<StorePlan>>> storePlans(PurchaseConfig c) async =>
      const Success([]);
  @override
  Future<Result<void>> buy(StorePlan plan) async => const Success(null);
  @override
  Future<Result<void>> restore() async =>
      restoreOk ? const Success(null) : const Error(_Fail());
  @override
  Stream<StoreOutcome> get outcomes => const Stream.empty();
  @override
  Future<Result<PixCharge?>> createCharge(PayPlan p, String m) async =>
      const Success(null);
  @override
  Future<Result<String>> chargeStatus() async => const Success('none');
  @override
  Future<Result<void>> cancelCard() async {
    cancels++;
    if (!cancelOk) return const Error(_Fail());
    overviewNow = SubscriptionInfo(
      provider: PayProvider.mercadopago,
      plan: overviewNow.plan,
      state: 'canceled',
      periodEnd: overviewNow.periodEnd,
      autoRenew: false,
    );
    return const Success(null);
  }
}

class _Auth implements AuthRepository {
  @override
  Future<PublicAppConfig?> publicConfig() async => null;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

SubscriptionInfo _sub(
  PayProvider p, {
  String state = 'active',
  bool? autoRenew = true,
}) => SubscriptionInfo(
  provider: p,
  plan: PayPlan.monthly,
  state: state,
  periodEnd: DateTime.now().add(const Duration(days: 20)),
  autoRenew: autoRenew,
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'app_language': AppLanguage.portuguese.name,
    });
    await sl.reset();
    sl.registerSingleton<AuthRepository>(_Auth());
  });

  Future<_PayRepo> openPage(
    WidgetTester tester,
    PayProvider here,
    SubscriptionInfo sub, {
    _PayRepo? repoIn,
  }) async {
    final repo = repoIn ?? _PayRepo(here, sub);
    final access = AccessCubit(_AccessRepo());
    sl.registerSingleton<PaymentsRepository>(repo);
    sl.registerFactory<PaymentsCubit>(() => PaymentsCubit(repo, access));
    await access.refresh(force: true);
    tester.view.physicalSize = const Size(900, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => LocaleCubit()),
          BlocProvider.value(value: access),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const MySubscriptionPage(),
        ),
      ),
    );
    // O botão "Gerenciar assinatura" (loja) tem animação infinita: sem pumpAndSettle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return repo;
  }

  final cancelBtn = find.text('Cancelar renovação');

  group('Texto por provedor/método', () {
    String info(AppLanguage l, SubscriptionInfo s) =>
        manageFor(PortalStrings(l), s, s.provider).text;
    final canceled = _sub(
      PayProvider.mercadopago,
      state: 'canceled',
      autoRenew: false,
    );
    test('cartão ativo', () {
      expect(
        info(AppLanguage.portuguese, _sub(PayProvider.mercadopago)),
        contains('Minha assinatura'),
      );
    });
    test('cartão cancelado nos 3 idiomas, sem texto de Pix', () {
      expect(
        info(AppLanguage.portuguese, canceled),
        contains('Renovação cancelada. Você mantém o Premium até'),
      );
      expect(
        info(AppLanguage.english, canceled),
        contains('Renewal cancelled. You keep Premium until'),
      );
      expect(
        info(AppLanguage.spanish, canceled),
        contains('Renovación cancelada. Mantienes Premium hasta'),
      );
      expect(info(AppLanguage.portuguese, canceled), isNot(contains('Pix')));
    });
    test('Pix, Apple, Google', () {
      expect(
        info(
          AppLanguage.english,
          _sub(PayProvider.mercadopago, autoRenew: false),
        ),
        contains('One-time Pix'),
      );
      expect(
        info(AppLanguage.spanish, _sub(PayProvider.apple)),
        contains('Apple'),
      );
      expect(
        info(AppLanguage.english, _sub(PayProvider.google)),
        contains('Google Play'),
      );
    });
  });

  group('Erros em Minha assinatura', () {
    testWidgets('histórico com erro: mensagem e Tentar de novo', (
      tester,
    ) async {
      final repo = _PayRepo(PayProvider.google, _sub(PayProvider.google))
        ..historyOk = false;
      await openPage(
        tester,
        PayProvider.google,
        _sub(PayProvider.google),
        repoIn: repo,
      );
      expect(find.text('Histórico de pagamentos'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsOneWidget);
    });

    testWidgets('histórico vazio continua escondido', (tester) async {
      await openPage(tester, PayProvider.google, _sub(PayProvider.google));
      expect(find.text('Histórico de pagamentos'), findsNothing);
    });

    testWidgets('restaurar com erro mostra mensagem', (tester) async {
      final repo = _PayRepo(PayProvider.google, _sub(PayProvider.google))
        ..restoreOk = false;
      await openPage(
        tester,
        PayProvider.google,
        _sub(PayProvider.google),
        repoIn: repo,
      );
      await tester.tap(find.text('Restaurar compras'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Não foi possível restaurar'), findsOneWidget);
    });
  });

  group('Cancelar renovação', () {
    for (final here in [PayProvider.mercadopago, PayProvider.google]) {
      testWidgets('cartão MP: botão aparece em $here (app e Web)', (
        tester,
      ) async {
        await openPage(tester, here, _sub(PayProvider.mercadopago));
        expect(cancelBtn, findsOneWidget);
      });
    }

    testWidgets('Pix avulso: sem botão e texto explica', (tester) async {
      await openPage(
        tester,
        PayProvider.google,
        _sub(PayProvider.mercadopago, autoRenew: false),
      );
      expect(cancelBtn, findsNothing);
      expect(find.textContaining('Pix avulso: não renova'), findsOneWidget);
    });

    testWidgets('Apple: sem botão, texto manda cancelar na loja', (
      tester,
    ) async {
      await openPage(tester, PayProvider.apple, _sub(PayProvider.apple));
      expect(cancelBtn, findsNothing);
      expect(find.textContaining('Cancele na App Store'), findsOneWidget);
    });

    testWidgets('Google Play: sem botão', (tester) async {
      await openPage(tester, PayProvider.google, _sub(PayProvider.google));
      expect(cancelBtn, findsNothing);
      expect(find.textContaining('Cancele no Google Play'), findsOneWidget);
    });

    testWidgets('sheet: Voltar não cancela', (tester) async {
      final repo = await openPage(
        tester,
        PayProvider.google,
        _sub(PayProvider.mercadopago),
      );
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();
      expect(find.text('Cancelar renovação?'), findsOneWidget);
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();
      expect(repo.cancels, 0);
      expect(cancelBtn, findsOneWidget);
    });

    testWidgets('sucesso: vira Cancelada, acesso segue até a data', (
      tester,
    ) async {
      final repo = await openPage(
        tester,
        PayProvider.google,
        _sub(PayProvider.mercadopago),
      );
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar renovação').last);
      await tester.pumpAndSettle();
      expect(repo.cancels, 1);
      expect(find.textContaining('Cancelada'), findsOneWidget);
      expect(find.text('Acesso até'), findsWidgets); // sem próxima cobrança
      expect(find.text('Próxima renovação'), findsNothing);
      expect(cancelBtn, findsNothing);
      expect(find.text('Premium ativo'), findsOneWidget);
    });

    testWidgets('erro: mensagem amigável e segue ativa', (tester) async {
      final repo = await openPage(
        tester,
        PayProvider.mercadopago,
        _sub(PayProvider.mercadopago),
      );
      repo.cancelOk = false;
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar renovação').last);
      await tester.pumpAndSettle();
      expect(find.text('Não foi possível cancelar'), findsOneWidget);
      expect(find.textContaining('continua ativa'), findsOneWidget);
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
      expect(find.text('Ativa'), findsOneWidget);
      expect(cancelBtn, findsOneWidget);
    });
  });

  group('textos por provedor nos 3 idiomas', () {
    for (final (lang, apple, google, pix) in [
      (
        AppLanguage.portuguese,
        'Cancele na App Store',
        'Cancele no Google Play',
        'Pix avulso: não renova',
      ),
      (
        AppLanguage.english,
        'Cancel in the App Store',
        'Cancel in Google Play',
        'One-time Pix: does not renew',
      ),
      (
        AppLanguage.spanish,
        'Cancela en la App Store',
        'Cancela en Google Play',
        'Pix único: no se renueva',
      ),
    ]) {
      test('$lang', () {
        final t = PortalStrings(lang);
        String f(PayProvider p, PayProvider here, {bool? renew = true}) =>
            manageFor(t, _sub(p, autoRenew: renew), here).text;
        expect(f(PayProvider.apple, PayProvider.apple), contains(apple));
        expect(f(PayProvider.google, PayProvider.google), contains(google));
        expect(
          f(PayProvider.mercadopago, PayProvider.google, renew: false),
          contains(pix),
        );
      });
    }
  });

  group('Como funciona', () {
    Future<void> pump(WidgetTester tester, Map<PayPlan, String> prices) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        BlocProvider(
          create: (_) => LocaleCubit(),
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(body: HowItWorksSheet(prices: prices)),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('preços do catálogo aparecem; nada fixo', (tester) async {
      await pump(tester, {
        PayPlan.monthly: 'R\$ 29,90',
        PayPlan.annual: 'R\$ 249,00',
      });
      expect(find.textContaining('R\$ 29,90'), findsOneWidget);
      expect(find.textContaining('R\$ 249,00'), findsOneWidget);
      expect(find.textContaining('19,90'), findsNothing);
      expect(find.textContaining('189,90'), findsNothing);
    });

    testWidgets('sem catálogo: sem valores; redação sem número', (
      tester,
    ) async {
      await pump(tester, const {});
      expect(find.textContaining('R\$'), findsNothing);
      expect(find.textContaining('os valores aparecem'), findsOneWidget);
      expect(
        find.textContaining('sujeita à disponibilidade do serviço'),
        findsOneWidget,
      );
    });

    testWidgets('rola até o fim e mostra o link de Política', (tester) async {
      await pump(tester, const {});
      await tester.scrollUntilVisible(
        find.text('Política de privacidade'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Política de privacidade'), findsOneWidget);
    });

    test('howItWorksPrices: MP usa catálogo; loja usa preço da loja', () {
      const t = PortalStrings(AppLanguage.portuguese);
      const cfg = PurchaseConfig(
        catalog: [
          PlanOffer(PayPlan.monthly, PayProvider.mercadopago, 'm', null, 2990),
        ],
      );
      expect(
        howItWorksPrices(
          const PaymentsState(config: cfg),
          PayProvider.mercadopago,
          t,
        ),
        {PayPlan.monthly: 'R\$ 29,90'},
      );
      expect(
        howItWorksPrices(
          const PaymentsState(config: cfg),
          PayProvider.google,
          t,
        ),
        isEmpty,
      );
    });
  });
}
