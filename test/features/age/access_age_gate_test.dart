import 'package:flutter_test/flutter_test.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/router/app_router.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';
import 'package:aura/features/access/domain/repositories/access_repository.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/age/domain/age_status.dart';

class _Repo implements AccessRepository {
  AccessStatus status = const AccessStatus(enforced: true, allowed: true);
  AgeStatus? age;
  int refreshes = 0, ageLoads = 0;
  bool signup = false;

  @override
  Future<Result<AccessStatus>> refresh() async {
    refreshes++;
    return Success(status);
  }

  @override
  Future<AgeStatus?> loadAgeStatus() async {
    ageLoads++;
    return age;
  }

  @override
  Future<AccessContext> loadContext() async => const AccessContext();
  @override
  Future<List<PendingLegal>?> loadPendingLegal() async => const [];
  @override
  Future<bool?> loadSignupPending() async => signup;
  @override
  Future<bool> acceptLegal(List<PendingLegal> docs, String platform) async =>
      true;
  @override
  Future<void> clear() async {}
}

const _unknown = AgeStatus(known: false);
const _adult = AgeStatus(known: true);
const _needsGuardian = AgeStatus(
  known: true,
  minor: true,
  needsUse: true,
  needsShare: true,
  blocked: 'guardian_required',
);

void main() {
  group('AccessCubit.gate (idade)', () {
    test('sem data (conta antiga): ageRequired mesmo sem bloqueio', () async {
      final repo = _Repo()..age = _unknown;
      final c = AccessCubit(repo, version: '1.1.0');
      await c.refresh(force: true);
      expect(c.gate, AccessGate.ageRequired);
      repo.age = _adult;
      await c.refreshAge();
      expect(c.gate, AccessGate.open);
    });

    test('menor sem autorização: guardianRequired antes do paywall', () async {
      final repo = _Repo()
        ..status = const AccessStatus(enforced: true, allowed: false)
        ..age = _needsGuardian;
      final c = AccessCubit(repo, version: '1.1.0');
      await c.refresh(force: true);
      expect(c.gate, AccessGate.guardianRequired);
      expect(c.isMinor, isTrue);
      // autorizado: o acesso é refeito (o teste começa depois) e cai no paywall/open.
      repo.age = const AgeStatus(
        known: true,
        minor: true,
        needsUse: true,
        useGranted: true,
      );
      repo.status = const AccessStatus(enforced: true, allowed: true);
      await c.refreshAge();
      expect(c.gate, AccessGate.open);
      expect(repo.refreshes, 2);
    });

    test('ordem: cadastro social vem antes da idade', () async {
      final repo = _Repo()
        ..age = _unknown
        ..signup = true;
      final c = AccessCubit(repo, version: '1.1.0');
      await c.refresh(force: true);
      expect(c.gate, AccessGate.signupRequired);
    });

    test(
      'falha de rede ao ler a idade nunca bloqueia e mantém o último',
      () async {
        final repo = _Repo()..age = null;
        final c = AccessCubit(repo, version: '1.1.0');
        await c.refresh(force: true);
        expect(c.gate, AccessGate.open);
        repo.age = _needsGuardian;
        await c.refresh(force: true);
        expect(c.gate, AccessGate.guardianRequired);
        repo.age = null; // sem resposta
        await c.refresh(force: true);
        await c.refreshAge();
        expect(c.gate, AccessGate.guardianRequired);
      },
    );

    test(
      'reserva: age_block do get_my_access quando a idade nunca carregou',
      () async {
        final repo = _Repo()
          ..status = AccessStatus.fromJson({
            'enforced': true,
            'allowed': false,
            'age_block': 'age_required',
          });
        final c = AccessCubit(repo, version: '1.1.0');
        await c.refresh(force: true);
        expect(c.gate, AccessGate.ageRequired);
      },
    );
  });

  group('gateRedirect / authRedirect (idade)', () {
    String? r(AccessGate g, String loc) =>
        gateRedirect(gate: g, location: loc, fullLocation: loc);

    test('ageRequired: só /idade e a política', () {
      for (final p in ['/home', '/assinatura', '/login', '/aceite-legal']) {
        expect(r(AccessGate.ageRequired, p), '/idade');
      }
      expect(r(AccessGate.ageRequired, '/idade'), isNull);
      expect(r(AccessGate.ageRequired, '/privacidade'), isNull);
      expect(r(AccessGate.ageRequired, '/autorizacao-responsavel'), '/idade');
    });

    test('guardianRequired: só o pedido ao responsável e a política', () {
      for (final p in ['/home', '/assinatura', '/idade']) {
        expect(r(AccessGate.guardianRequired, p), '/autorizacao-responsavel');
      }
      expect(
        r(AccessGate.guardianRequired, '/autorizacao-responsavel'),
        isNull,
      );
      expect(r(AccessGate.guardianRequired, '/privacidade'), isNull);
    });

    test('aberto: telas de idade saem para /home', () {
      expect(r(AccessGate.open, '/idade'), '/home');
      expect(r(AccessGate.open, '/autorizacao-responsavel'), '/home');
    });

    test('/responsavel é público: sem sessão e com qualquer gate', () {
      expect(authRedirect(hasSession: false, location: '/responsavel'), isNull);
      for (final g in AccessGate.values) {
        expect(r(g, '/responsavel'), isNull, reason: '$g');
        expect(
          authRedirect(hasSession: true, location: '/responsavel', gate: g),
          isNull,
          reason: '$g',
        );
      }
    });

    test('/idade e /autorizacao-responsavel exigem sessão', () {
      expect(authRedirect(hasSession: false, location: '/idade'), '/login');
      expect(
        authRedirect(hasSession: false, location: '/autorizacao-responsavel'),
        '/login',
      );
    });
  });
}
