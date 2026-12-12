import 'package:flutter_test/flutter_test.dart';
import 'package:aura/core/router/app_router.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';

void main() {
  String? r(AccessGate g, String loc, {String? to}) =>
      gateRedirect(gate: g, location: loc, fullLocation: loc, to: to);

  test('paywall barra estudo, deep link e rotas diretas', () {
    for (final p in ['/login', '/apresentacao', '/cadastro', '/aluno/x']) {
      expect(r(AccessGate.paywall, p), '/assinatura');
    }
    expect(r(AccessGate.paywall, '/assinatura'), isNull);
    expect(r(AccessGate.paywall, '/minha-assinatura'), isNull);
  });

  test(
    'gate suave: sem acesso a Home segue aberta; verificando volta a ela',
    () {
      expect(r(AccessGate.paywall, '/home'), isNull);
      expect(r(AccessGate.paywall, '/onboarding'), isNull);
      expect(r(AccessGate.paywall, '/verificando', to: '/home'), '/home');
      expect(r(AccessGate.paywall, '/verificando'), '/home');
    },
  );

  test('portal nunca é barrado pelo paywall', () {
    expect(r(AccessGate.paywall, '/partners/finance'), isNull);
    expect(r(AccessGate.connectionRequired, '/partners'), isNull);
  });

  test('conexão e versão têm destino próprio', () {
    expect(r(AccessGate.connectionRequired, '/home'), '/conectar');
    expect(r(AccessGate.updateRequired, '/home'), '/atualizar');
  });

  test('resolvendo leva à verificação e volta ao destino, só interno', () {
    expect(r(AccessGate.resolving, '/home'), '/verificando?to=%2Fhome');
    expect(
      r(AccessGate.open, '/verificando', to: '/onboarding'),
      '/onboarding',
    );
    expect(r(AccessGate.open, '/verificando', to: '//evil.com'), '/home');
    expect(r(AccessGate.open, '/verificando'), '/home');
  });

  test('aberto: paywall voluntário fica; telas de bloqueio saem', () {
    expect(r(AccessGate.open, '/assinatura'), isNull);
    expect(r(AccessGate.open, '/conectar'), '/home');
    expect(r(AccessGate.open, '/atualizar'), '/home');
  });

  test(
    'cadastro social incompleto: só a própria tela e a política; nem refresh nem URL direta contornam',
    () {
      for (final p in [
        '/home',
        '/onboarding',
        '/login',
        '/assinatura',
        '/conectar',
        '/aceite-legal',
        '/minha-assinatura',
      ]) {
        expect(r(AccessGate.signupRequired, p), '/completar-cadastro');
      }
      expect(r(AccessGate.signupRequired, '/completar-cadastro'), isNull);
      expect(r(AccessGate.signupRequired, '/privacidade'), isNull);
      // concluído: a tela sai e quem decide onboarding é o marcador de configuração
      expect(r(AccessGate.open, '/completar-cadastro'), '/home');
    },
  );

  test('reaceite legal: só aceite, documentos e portal; aceito libera', () {
    for (final p in [
      '/home',
      '/assinatura',
      '/conectar',
      '/minha-assinatura',
    ]) {
      expect(r(AccessGate.legalRequired, p), '/aceite-legal');
    }
    expect(r(AccessGate.legalRequired, '/aceite-legal'), isNull);
    expect(r(AccessGate.legalRequired, '/privacidade'), isNull);
    expect(r(AccessGate.legalRequired, '/partners/finance'), isNull);
    expect(r(AccessGate.open, '/aceite-legal'), '/home');
  });
}
