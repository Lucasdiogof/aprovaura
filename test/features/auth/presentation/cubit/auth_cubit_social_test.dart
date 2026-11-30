import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/auth/data/social_sign_in.dart';
import 'package:aura/features/auth/domain/entities/app_user.dart';
import 'package:aura/features/auth/domain/entities/social_auth.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:aura/features/auth/presentation/cubit/auth_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'dart:convert';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late AuthRepository repo;
  const user = AppUser(id: 'u1', email: 'a@b.com');

  setUpAll(() => registerFallbackValue(SocialProvider.google));

  setUp(() {
    repo = _MockAuthRepository();
    when(() => repo.prepareSocialAccount()).thenAnswer((_) async {});
    when(() => repo.currentUser).thenReturn(user);
  });

  group('login social (testes simulados, sem provedor real)', () {
    blocTest<AuthCubit, AuthState>(
      'fluxo nativo: [Loading, Success(viaSocial)] e prepara a conta',
      build: () {
        when(
          () => repo.signInWithSocial(
            SocialProvider.apple,
            next: any(named: 'next'),
          ),
        ).thenAnswer((_) async => const Success(SocialOutcome.signedIn));
        return AuthCubit(repo);
      },
      act: (c) => c.signInSocial(SocialProvider.apple),
      expect: () => [
        const AuthLoading(),
        const AuthSuccess(user, viaSocial: true),
      ],
      verify: (_) => verify(() => repo.prepareSocialAccount()).called(1),
    );

    blocTest<AuthCubit, AuthState>(
      'cancelar NÃO trava: volta a Initial sem erro',
      build: () {
        when(
          () => repo.signInWithSocial(any(), next: any(named: 'next')),
        ).thenAnswer((_) async => const Success(SocialOutcome.cancelled));
        return AuthCubit(repo);
      },
      act: (c) => c.signInSocial(SocialProvider.google),
      expect: () => [const AuthLoading(), const AuthInitial()],
    );

    blocTest<AuthCubit, AuthState>(
      'falha: AuthError com a mensagem e sem ficar em loading',
      build: () {
        when(
          () => repo.signInWithSocial(any(), next: any(named: 'next')),
        ).thenAnswer((_) async => Error(AuthFailure('falhou')));
        return AuthCubit(repo);
      },
      act: (c) => c.signInSocial(SocialProvider.google),
      expect: () => [const AuthLoading(), const AuthError('falhou')],
    );

    blocTest<AuthCubit, AuthState>(
      'OAuth no navegador: aguarda o retorno e conclui quando a sessão chega',
      build: () {
        when(
          () => repo.signInWithSocial(any(), next: any(named: 'next')),
        ).thenAnswer((_) async => const Success(SocialOutcome.awaitingBrowser));
        when(() => repo.waitForBrowserSignIn()).thenAnswer((_) async => user);
        return AuthCubit(repo);
      },
      act: (c) => c.signInSocial(SocialProvider.google),
      expect: () => [
        const AuthLoading(),
        const AuthSuccess(user, viaSocial: true),
      ],
    );

    blocTest<AuthCubit, AuthState>(
      'OAuth no navegador sem retorno (timeout): destrava',
      build: () {
        when(
          () => repo.signInWithSocial(any(), next: any(named: 'next')),
        ).thenAnswer((_) async => const Success(SocialOutcome.awaitingBrowser));
        when(() => repo.waitForBrowserSignIn()).thenAnswer((_) async => null);
        return AuthCubit(repo);
      },
      act: (c) => c.signInSocial(SocialProvider.apple),
      expect: () => [const AuthLoading(), const AuthInitial()],
    );

    blocTest<AuthCubit, AuthState>(
      'voltou do navegador sem sessão: cancelBrowserWait destrava a tela',
      build: () {
        when(() => repo.currentUser).thenReturn(null);
        when(
          () => repo.signInWithSocial(any(), next: any(named: 'next')),
        ).thenAnswer((_) async => const Success(SocialOutcome.awaitingBrowser));
        when(() => repo.waitForBrowserSignIn()).thenAnswer(
          (_) => Future.delayed(const Duration(seconds: 5), () => null),
        );
        return AuthCubit(repo);
      },
      act: (c) async {
        unawaited2(c.signInSocial(SocialProvider.google));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await c.cancelBrowserWait();
      },
      wait: const Duration(seconds: 6),
      expect: () => [const AuthLoading(), const AuthInitial()],
    );

    blocTest<AuthCubit, AuthState>(
      'segundo toque durante o loading é ignorado (sem duplo login)',
      build: () {
        when(
          () => repo.signInWithSocial(any(), next: any(named: 'next')),
        ).thenAnswer(
          (_) => Future.delayed(
            const Duration(milliseconds: 30),
            () => const Success(SocialOutcome.signedIn),
          ),
        );
        return AuthCubit(repo);
      },
      act: (c) async {
        final first = c.signInSocial(SocialProvider.google);
        await c.signInSocial(SocialProvider.apple);
        await first;
      },
      verify: (_) => verify(
        () => repo.signInWithSocial(any(), next: any(named: 'next')),
      ).called(1),
    );
  });

  group('nonce (Apple)', () {
    test(
      'o hash enviado à Apple é o SHA-256 do nonce puro enviado ao Supabase',
      () {
        final n = newNonce();
        expect(n.hashed, sha256.convert(utf8.encode(n.raw)).toString());
        expect(n.raw.length, greaterThanOrEqualTo(40));
        expect(newNonce().raw, isNot(n.raw));
      },
    );
  });
}

void unawaited2(Future<void> f) {}
