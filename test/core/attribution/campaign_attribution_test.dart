import 'dart:math';

import 'package:aura/core/attribution/campaign_attribution.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late List<(String, Map<String, Object?>)> calls;
  late bool online;
  late DateTime clock;

  Future<CampaignAttribution> build(String? referrer, {int seed = 1}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    calls = [];
    online = true;
    clock = DateTime.utc(2026, 12, 8, 15);
    return CampaignAttribution(
      prefs,
      referrerReader: () async => referrer,
      sender: (fn, p) async {
        if (!online) return false;
        calls.add((fn, p));
        return true;
      },
      now: () => clock,
      random: Random(seed),
    );
  }

  const meta =
      'utm_source=meta&utm_medium=paid&utm_campaign=apv01&utm_content=as01&utm_term=cr01';

  test('parse aceita só ids genéricos de campanha da Meta', () {
    final ok = CampaignAttribution.parse(meta);
    expect(ok?.campaign, 'apv01');
    expect(ok?.adset, 'as01');
    expect(ok?.creative, 'cr01');
    expect(CampaignAttribution.parse(null), isNull);
    expect(
      CampaignAttribution.parse('utm_source=google-play&utm_medium=organic'),
      isNull,
    );
    expect(
      CampaignAttribution.parse('utm_source=meta&utm_campaign=Rua Tal 123'),
      isNull,
    );
    expect(CampaignAttribution.parse('utm_source=meta&utm_campaign=x'), isNull);
    expect(
      CampaignAttribution.parse('utm_source=meta&utm_campaign=apv01&gclid=ABC'),
      isNotNull,
    );
  });

  test('orgânico não grava nem envia nada', () async {
    final a = await build('utm_source=google-play&utm_medium=organic');
    await a.start();
    await a.event('signup');
    await a.questionAnswered();
    expect(a.isAttributed, isFalse);
    expect(calls, isEmpty);
  });

  test(
    'instalação atribuída envia só campanha, conjunto, criativo e token aleatório',
    () async {
      final a = await build(meta);
      await a.start();
      expect(a.isAttributed, isTrue);
      final install = calls.firstWhere(
        (c) => c.$1 == 'record_campaign_install',
      );
      expect(install.$2.keys.toSet(), {
        'p_token',
        'p_campaign',
        'p_adset',
        'p_creative',
      });
      expect(
        install.$2['p_token'],
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
      await a.start();
      expect(
        calls.where((c) => c.$1 == 'record_campaign_install'),
        hasLength(1),
        reason: 'referrer lido uma vez só',
      );
    },
  );

  test('marcos são enviados uma vez; 10 questões contam localmente', () async {
    final a = await build(meta);
    await a.start();
    await a.event('signup');
    await a.event('signup');
    for (var i = 0; i < 15; i++) {
      await a.questionAnswered();
    }
    await a.event('first_session');
    final names = calls
        .where((c) => c.$1 == 'record_campaign_event')
        .map((c) => c.$2['p_event'])
        .toList();
    expect(names, [
      'signup',
      'first_question',
      'ten_questions',
      'first_session',
    ]);
  });

  test(
    'evento desconhecido é ignorado e ping diário acontece no máximo uma vez por dia',
    () async {
      final a = await build(meta);
      await a.start();
      await a.event('retencao_d1');
      await a.start();
      expect(
        calls.where((c) => c.$1 == 'record_campaign_active'),
        hasLength(1),
      );
      clock = clock.add(const Duration(days: 1));
      await a.start();
      expect(
        calls.where((c) => c.$1 == 'record_campaign_active'),
        hasLength(2),
      );
      expect(calls.any((c) => c.$2['p_event'] == 'retencao_d1'), isFalse);
    },
  );

  test('falha de rede guarda e reenvia na próxima abertura', () async {
    final a = await build(meta);
    online = false;
    await a.start();
    await a.event('signup');
    expect(calls, isEmpty);
    online = true;
    await a.start();
    expect(
      calls.map((c) => c.$1),
      containsAll(['record_campaign_install', 'record_campaign_event']),
    );
  });

  test(
    'o link real do anúncio preserva os parâmetros até o Install Referrer',
    () async {
      const link =
          'https://play.google.com/store/apps/details?id=com.lucasdiogof.aprovaura&referrer=utm_source%3Dmeta%26utm_medium%3Dpaid%26utm_campaign%3Dapv01%26utm_content%3Das01%26utm_term%3Dcr03';
      // A Play entrega ao app o valor decodificado de `referrer`.
      final referrer = Uri.parse(link).queryParameters['referrer'];
      expect(referrer, meta.replaceAll('cr01', 'cr03'));
      final a = await build(referrer);
      await a.start();
      expect(calls.first.$2['p_campaign'], 'apv01');
      expect(calls.first.$2['p_creative'], 'cr03');
    },
  );

  test(
    'reinstalação gera novo token e é contada como nova instalação',
    () async {
      final a = await build(meta);
      await a.start();
      final first = calls.first.$2['p_token'];
      final b = await build(
        meta,
        seed: 2,
      ); // aparelho limpo: SharedPreferences zeradas
      await b.start();
      expect(calls.first.$2['p_token'], isNot(first));
    },
  );

  test('falha do remetente nunca derruba o app', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = CampaignAttribution(
      prefs,
      referrerReader: () async => meta,
      sender: (_, _) async => throw StateError('rede'),
    );
    await a.start();
    await a.event('signup');
    await a.questionAnswered();
  });

  test('leitura do referrer que falha deixa o app orgânico', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = CampaignAttribution(
      prefs,
      referrerReader: () async => throw StateError('play indisponível'),
      sender: (_, _) async => true,
    );
    await a.start();
    expect(a.isAttributed, isFalse);
  });
}
