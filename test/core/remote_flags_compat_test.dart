import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/features/access/data/access_grant_verifier.dart';
import 'package:aura/features/access/data/access_repository_impl.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';
import 'package:aura/features/content_category/data/category_rpc.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/presentation/cubit/content_category_cubit.dart';
import 'package:aura/features/essay/domain/entities/essay_attempt.dart';
import 'package:aura/features/payments/domain/payments.dart';
import 'package:aura/features/access/domain/repositories/access_repository.dart';
import 'package:aura/core/error/result.dart';

/// Flags remotas e compatibilidade: o app novo lê respostas de servidor
/// antigas/novas sem quebrar, abre com dados locais antigos e usa o fallback
/// quando uma RPC ainda não existe (PGRST202).
void main() {
  group('get_my_access: respostas de formatos diferentes', () {
    test('modelo desligado, payload mínimo (servidor antigo): aberto', () {
      final s = AccessStatus.fromJson({'enforced': false, 'allowed': true});
      expect(s.isBlocked, isFalse);
      expect(s.minVersion, isEmpty);
      expect(s.sources, isEmpty);
    });

    test('campos novos/desconhecidos são ignorados', () {
      final s = AccessStatus.fromJson({
        'enforced': true,
        'allowed': true,
        'campo_do_futuro': {'x': 1},
        'sources': [
          {'source': 'trial', 'state': 'active', 'extra': 1},
          'google',
        ],
        'min_version': {'android': null, 'ios': '2.0.0', 'web': null},
      });
      expect(s.sources, ['trial', 'google']);
      expect(s.minVersion['ios'], '2.0.0');
      expect(s.isBlocked, isFalse);
    });

    test('min_version só orienta quando o modelo está ligado (gate)', () {
      expect(isVersionBelow('1.0.0', null), isFalse);
      expect(isVersionBelow('1.0.0', ''), isFalse);
      expect(isVersionBelow('1.0.0+5', '1.0.1'), isTrue);
      expect(isVersionBelow('1.2.0', '1.2.0'), isFalse);
    });
  });

  group('get_purchase_config: catálogo remoto, provedores desligados', () {
    test('nenhum provedor habilitado: nada para comprar', () {
      final c = PurchaseConfig.fromJson({
        'enabled': {'apple': false, 'google': false, 'mercadopago': false},
        'catalog': [
          {
            'plan': 'monthly',
            'provider': 'google',
            'product_id': 'aprovaura_premium',
            'base_plan_id': 'monthly',
            'reference_price_cents': 1990,
          },
        ],
      });
      for (final p in PayProvider.values) {
        expect(c.isEnabled(p), isFalse);
      }
      expect(c.catalog.single.productId, 'aprovaura_premium');
      expect(c.catalog.single.basePlanId, 'monthly');
    });

    test('provedor/plano desconhecido é ignorado, sem quebrar', () {
      final c = PurchaseConfig.fromJson({
        'enabled': {'novo_provedor': true, 'apple': true},
        'catalog': [
          {'plan': 'weekly', 'provider': 'apple', 'product_id': 'x'},
          {'plan': 'annual', 'provider': 'paypal', 'product_id': 'y'},
          {
            'plan': 'annual',
            'provider': 'apple',
            'product_id': 'aprovaura_premium_annual',
          },
        ],
      });
      expect(c.isEnabled(PayProvider.apple), isTrue);
      expect(c.catalog.map((o) => o.productId), [
        'aprovaura_premium_annual',
      ]);
    });

    test('resposta vazia: sem catálogo e sem provedores', () {
      final c = PurchaseConfig.fromJson({});
      expect(c.catalog, isEmpty);
      expect(c.isEnabled(PayProvider.google), isFalse);
    });
  });

  group('Redação por IA: motivos do servidor', () {
    test('não configurada é neutra; limite e indisponibilidade mapeados', () {
      expect(
        EssayEvaluationFailure.fromReason('not_configured'),
        EssayEvaluationFailure.notConfigured,
      );
      expect(
        EssayEvaluationFailure.fromReason('provider_unavailable'),
        EssayEvaluationFailure.providerUnavailable,
      );
      expect(
        EssayEvaluationFailure.fromReason('daily_limit_reached'),
        EssayEvaluationFailure.dailyLimitReached,
      );
      expect(
        EssayEvaluationFailure.fromReason('not_allowed'),
        EssayEvaluationFailure.notAllowed,
      );
      expect(
        EssayEvaluationFailure.fromReason('motivo_novo'),
        EssayEvaluationFailure.unexpected,
      );
      expect(
        EssayEvaluationFailure.fromReason(null),
        EssayEvaluationFailure.unexpected,
      );
    });
  });

  group('migração de dados locais: versões antigas -> app novo', () {
    test('cache offline com chaves antigas/corrompidas é só um miss', () async {
      SharedPreferences.setMockInitialValues({
        // Versão antiga do cache e valores inválidos.
        'offline.v0.pub.questions.pt-BR.n1.all': '[{"id":"1"}]',
        'offline.v1.pub.questions.pt-BR.n1.all.all': '{not json',
        'offline.v1.pub.catalog.x': '"uma string"',
        'offline.v1.usr.u1.progress': '',
        // Chave de "matérias em foco" removida em versões anteriores.
        'focus_subjects.u1': '["matematica"]',
      });
      final cache = OfflineCache(await SharedPreferences.getInstance());
      expect(cache.read(cache.publicKey('questions.pt-BR.n1.all.all')), isNull);
      expect(cache.read('offline.v1.pub.catalog.x'), 'uma string');
      expect(cache.read(cache.userKey('u1', 'progress')), isNull);
      expect(cache.read(cache.publicKey('inexistente')), isNull);
      // Limpar dados de usuário não toca chaves antigas nem de outros prefixos.
      await cache.clearUserData();
      expect(
        (await SharedPreferences.getInstance()).getString(
          'focus_subjects.u1',
        ),
        isNotNull,
      );
    });

    test('objetivo salvo inválido ou chave antiga: abre em ENEM', () async {
      SharedPreferences.setMockInitialValues({
        'content_category.u1': 'categoria_removida',
        'content_category.anon': '',
      });
      final prefs = await SharedPreferences.getInstance();
      expect(ContentCategoryCubit(prefs, () => 'u1').state, ContentCategory.enem);
      expect(
        ContentCategoryCubit(prefs, () => null).state,
        ContentCategory.enem,
      );
      expect(
        ContentCategoryCubit(prefs, () => 'sem_chave').state,
        ContentCategory.enem,
      );
    });

    test(
      'acesso: autorização/obrigações guardadas corrompidas não derrubam',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        final deadPort = server.port;
        await server.close(force: true); // sem rede
        SharedPreferences.setMockInitialValues({
          'access.v1.grant.u-1': 'lixo.lixo.lixo',
          'access.v1.legal.u-1': '{não é lista',
          'access.v1.seen.u-1': 123,
        });
        final prefs = await SharedPreferences.getInstance();
        final repo = AccessRepositoryImpl(
          await _client(deadPort),
          prefs,
          const AccessGrantVerifier(),
        );
        final r = await repo.refresh();
        final s = (r as Success<AccessStatus>).data;
        // Sem histórico de "modelo ligado": segue aberto como antes.
        expect(s.isBlocked, isFalse);
        expect(prefs.getString('access.v1.grant.u-1'), isNull);
        expect(await repo.loadPendingLegal(), isNull);
        expect(repo, isA<AccessRepository>());
      },
    );
  });

  group('categoryRpc: RPC sem p_category (servidor antigo)', () {
    test('PGRST202 cai para a chamada antiga; com a nova, filtra', () async {
      final http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final bodies = <Map<String, dynamic>>[];
      var supportsCategory = false;
      http.listen((req) async {
        final body =
            jsonDecode(await utf8.decoder.bind(req).join())
                as Map<String, dynamic>;
        bodies.add(body);
        req.response.headers.contentType = ContentType.json;
        if (body.containsKey('p_category') && !supportsCategory) {
          req.response.statusCode = 404;
          req.response.write(
            jsonEncode({
              'code': 'PGRST202',
              'message': 'Could not find the function',
            }),
          );
        } else {
          req.response.write(jsonEncode([]));
        }
        await req.response.close();
      });
      final client = SupabaseClient('http://127.0.0.1:${http.port}', 'anon');
      await categoryRpc(client, 'f', {'p_x': 1}, ContentCategory.enem);
      expect(bodies.length, 2);
      expect(bodies.first['p_category'], 'enem');
      expect(bodies.last.containsKey('p_category'), isFalse);
      bodies.clear();
      supportsCategory = true;
      await categoryRpc(client, 'f', {'p_x': 1}, ContentCategory.concurso);
      expect(bodies.single['p_category'], 'concurso');
      await http.close(force: true);
    });
  });
}

String _jwt() {
  String b(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final exp =
      DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/
      1000;
  return '${b({'alg': 'HS256', 'typ': 'JWT'})}.${b({'sub': 'u-1', 'exp': exp, 'role': 'authenticated'})}.sig';
}

Future<SupabaseClient> _client(int port) async {
  final c = SupabaseClient('http://127.0.0.1:$port', 'anon-key');
  await c.auth.recoverSession(
    jsonEncode({
      'access_token': _jwt(),
      'refresh_token': 'r',
      'token_type': 'bearer',
      'expires_in': 7200,
      'expires_at':
          DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/
          1000,
      'user': {
        'id': 'u-1',
        'aud': 'authenticated',
        'app_metadata': <String, Object?>{},
        'user_metadata': <String, Object?>{},
        'created_at': '2026-01-01T00:00:00Z',
      },
    }),
  );
  return c;
}
