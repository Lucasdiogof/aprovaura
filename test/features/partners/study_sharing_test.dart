import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aura/features/age/domain/age_status.dart';
import 'package:aura/features/partners/domain/study_sharing.dart';
import 'package:aura/features/partners/presentation/cubit/study_sharing_cubit.dart';
import 'package:aura/features/partners/presentation/widgets/study_sharing_section.dart';
import '../../helpers/pump_app.dart';

Map<String, dynamic> _j({
  bool partner = true,
  bool shares = false,
  bool eligible = false,
  bool needsGuardian = false,
  Map<String, dynamic>? pending,
}) => {
  'has_partner': partner,
  'shares': shares,
  'eligible': eligible,
  'needs_guardian': needsGuardian,
  'pending': pending,
};

class _Repo implements StudySharingRepository {
  Map<String, dynamic> json = _j();
  final calls = <String>[];
  bool ok = true;

  @override
  Future<Map<String, dynamic>?> load() async => json;

  @override
  Future<bool> setSharing(bool on) async {
    calls.add('set:$on');
    if (ok) json = _j(eligible: true, shares: on);
    return ok;
  }

  @override
  Future<bool> authorizeAdult() async {
    calls.add('adult');
    if (ok) json = _j(eligible: true);
    return ok;
  }
}

AgeStatus _age(String? requestStatus) => AgeStatus(
  known: true,
  minor: true,
  needsShare: true,
  request: requestStatus == null ? null : GuardianRequestInfo(status: requestStatus),
);

void main() {
  group('SharingView.derive', () {
    test('sem professor: noTeacher', () {
      expect(SharingView.derive(_j(partner: false), null).phase, SharingPhase.noTeacher);
    });
    test('ativo, autorizado desligado, pendente', () {
      expect(SharingView.derive(_j(shares: true, eligible: true), null).phase, SharingPhase.active);
      expect(SharingView.derive(_j(eligible: true), null).phase, SharingPhase.authorizedOff);
      final v = SharingView.derive(
        _j(pending: {'email_masked': 'ab***@x.com', 'expires_at': '2027-01-10T10:00:00Z'}, needsGuardian: true),
        _age('pending'),
      );
      expect(v.phase, SharingPhase.pending);
      expect(v.maskedEmail, 'ab***@x.com');
      expect(v.expiresAt, isNotNull);
    });
    test('menor: vencido, revogado e sem pedido', () {
      expect(SharingView.derive(_j(needsGuardian: true), _age('expired')).phase, SharingPhase.expired);
      expect(SharingView.derive(_j(needsGuardian: true), _age('granted')).phase, SharingPhase.revoked);
      final v = SharingView.derive(_j(needsGuardian: true), _age(null));
      expect(v.phase, SharingPhase.needsAuthorization);
      expect(v.needsGuardian, isTrue);
    });
    test('adulto sem autorização nunca vira vencido/revogado', () {
      expect(SharingView.derive(_j(), const AgeStatus(known: true)).phase, SharingPhase.needsAuthorization);
    });
  });

  group('StudySharingCubit', () {
    test('ligar e desligar relê o estado; falha marca failed', () async {
      final repo = _Repo()..json = _j(eligible: true);
      final c = StudySharingCubit(repo);
      await c.load();
      expect(c.state.view!.phase, SharingPhase.authorizedOff);
      await c.setSharing(true);
      expect(c.state.view!.phase, SharingPhase.active);
      await c.setSharing(false);
      expect(c.state.view!.phase, SharingPhase.authorizedOff);
      repo.ok = false;
      await c.setSharing(true);
      expect(c.state.failed, isTrue);
      expect(repo.calls, ['set:true', 'set:false', 'set:true']);
      await c.close();
    });
  });

  group('StudySharingSection', () {
    Future<_Repo> pump(WidgetTester t, _Repo repo, {AgeStatus? age, Future<void> Function(BuildContext)? ask}) async {
      t.view.physicalSize = const Size(800, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final cubit = StudySharingCubit(repo, ageNow: () => age);
      await cubit.load();
      await t.pumpApp(
        Scaffold(
          body: SingleChildScrollView(
            child: StudySharingSection(cubit: cubit, onRequestGuardian: ask),
          ),
        ),
      );
      await t.pumpAndSettle();
      return repo;
    }

    testWidgets('sem professor não aparece', (t) async {
      await pump(t, _Repo()..json = _j(partner: false));
      expect(find.byKey(const Key('study-sharing-card')), findsNothing);
    });

    testWidgets('adulto: autoriza num diálogo que explica os dados e depois ativa/desativa', (t) async {
      final repo = await pump(t, _Repo());
      await t.tap(find.byKey(const Key('sharing-action')));
      await t.pumpAndSettle();
      expect(find.textContaining('seu nome e suas estatísticas de estudo'), findsOneWidget);
      await t.tap(find.byKey(const Key('sharing-confirm')));
      await t.pumpAndSettle();
      expect(repo.calls, ['adult']);
      expect(find.text('Ativar'), findsOneWidget);
      await t.tap(find.byKey(const Key('sharing-action')));
      await t.pumpAndSettle();
      expect(find.text('Desativar'), findsOneWidget);
      await t.tap(find.byKey(const Key('sharing-action')));
      await t.pumpAndSettle();
      expect(repo.calls, ['adult', 'set:true', 'set:false']);
    });

    testWidgets('menor sem pedido: pede ao responsável, nunca autoriza sozinho', (t) async {
      var asked = 0;
      final repo = await pump(
        t,
        _Repo()..json = _j(needsGuardian: true),
        age: _age(null),
        ask: (_) async => asked++,
      );
      expect(find.text('Pedir ao responsável'), findsOneWidget);
      await t.tap(find.byKey(const Key('sharing-action')));
      await t.pumpAndSettle();
      expect(asked, 1);
      expect(repo.calls, isEmpty);
    });

    testWidgets('pendente mostra o e-mail mascarado e permite reenviar', (t) async {
      await pump(
        t,
        _Repo()..json = _j(needsGuardian: true, pending: {'email_masked': 'ma***@x.com'}),
        age: _age('pending'),
      );
      expect(find.textContaining('ma***@x.com'), findsOneWidget);
      expect(find.text('Reenviar'), findsOneWidget);
    });

    testWidgets('vencido oferece pedir de novo', (t) async {
      await pump(t, _Repo()..json = _j(needsGuardian: true), age: _age('expired'));
      expect(find.textContaining('venceu'), findsOneWidget);
      expect(find.text('Pedir de novo'), findsOneWidget);
    });

    testWidgets('revogado explica e oferece pedir de novo', (t) async {
      await pump(t, _Repo()..json = _j(needsGuardian: true), age: _age('granted'));
      expect(find.textContaining('revogada'), findsOneWidget);
      expect(find.text('Pedir de novo'), findsOneWidget);
    });

    testWidgets('"O que é compartilhado" explica as três coisas separadas', (t) async {
      await pump(t, _Repo()..json = _j(needsGuardian: true), age: _age(null));
      await t.tap(find.byKey(const Key('sharing-what')));
      await t.pumpAndSettle();
      expect(find.textContaining('três coisas separadas'), findsOneWidget);
      expect(find.textContaining('dada pelo seu responsável'), findsOneWidget);
    });
  });
}
