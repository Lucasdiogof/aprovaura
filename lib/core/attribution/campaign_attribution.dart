import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:play_install_referrer/play_install_referrer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/env_config.dart';

/// Mensuração agregada de campanhas pelo Google Play Install Referrer.
///
/// Só age em instalações Android que chegaram com um referrer `utm_source=meta` de campanha. Orgânico não grava
/// nada. O token da instalação é aleatório, fica no aparelho e nunca é enviado junto de conta, e-mail ou ID de
/// publicidade; as chamadas vão sem a sessão do estudante (só a chave pública). Ver docs/marketing/MENSURACAO_CAMPANHAS.md.
class CampaignAttribution {
  CampaignAttribution(
    this._prefs, {
    Future<String?> Function()? referrerReader,
    Future<bool> Function(String fn, Map<String, Object?> params)? sender,
    DateTime Function()? now,
    Random? random,
  }) : _readReferrer = referrerReader ?? _defaultReferrer,
       _send = sender ?? _defaultSender,
       _now = now ?? DateTime.now,
       _random = random ?? Random.secure();

  static const _kChecked = 'attr.checked';
  static const _kToken = 'attr.token';
  static const _kSent = 'attr.sent';
  static const _kAnswers = 'attr.answers';
  static const _kLastActive = 'attr.last_active';
  static const _kPending = 'attr.pending';

  static final _id = RegExp(r'^[a-z0-9_-]{1,40}$');
  static const events = {
    'signup',
    'first_question',
    'ten_questions',
    'first_session',
    'paywall_view',
    'subscribed',
  };

  final SharedPreferences _prefs;
  final Future<String?> Function() _readReferrer;
  final Future<bool> Function(String fn, Map<String, Object?> params) _send;
  final DateTime Function() _now;
  final Random _random;

  bool get isAttributed => _prefs.getString(_kToken) != null;

  /// Referrer da Play -> identificadores genéricos, ou null (orgânico, outra origem ou formato fora do padrão).
  @visibleForTesting
  static ({String campaign, String adset, String creative})? parse(
    String? referrer,
  ) {
    if (referrer == null || referrer.isEmpty || referrer.length > 400)
      return null;
    final Map<String, String> q;
    try {
      q = Uri.splitQueryString(referrer);
    } catch (_) {
      return null;
    }
    if (q['utm_source'] != 'meta') return null;
    final campaign = q['utm_campaign'] ?? '';
    final adset = q['utm_content'] ?? '';
    final creative = q['utm_term'] ?? '';
    if (campaign.length < 2 || !_id.hasMatch(campaign)) return null;
    if (adset.isNotEmpty && !_id.hasMatch(adset)) return null;
    if (creative.isNotEmpty && !_id.hasMatch(creative)) return null;
    return (campaign: campaign, adset: adset, creative: creative);
  }

  /// Chamar uma vez por abertura do app, depois de preparar SharedPreferences. Nunca lança.
  Future<void> start() async {
    try {
      if (!_prefs.containsKey(_kChecked)) {
        await _prefs.setBool(_kChecked, true);
        final parsed = parse(await _readReferrer());
        if (parsed != null) {
          final token = _newToken();
          await _prefs.setString(_kToken, token);
          await _deliver('record_campaign_install', {
            'p_token': token,
            'p_campaign': parsed.campaign,
            'p_adset': parsed.adset,
            'p_creative': parsed.creative,
          });
        }
      }
      final token = _prefs.getString(_kToken);
      if (token == null) return;
      final today = _day(_now());
      if (_prefs.getString(_kLastActive) != today) {
        await _prefs.setString(_kLastActive, today);
        await _deliver('record_campaign_active', {'p_token': token});
      }
      await _flush();
    } catch (_) {}
  }

  /// Registra um marco (uma vez por instalação). Sem atribuição: não faz nada.
  Future<void> event(String name) async {
    try {
      final token = _prefs.getString(_kToken);
      if (token == null || !events.contains(name)) return;
      final sent = _prefs.getStringList(_kSent) ?? const <String>[];
      if (sent.contains(name)) return;
      await _prefs.setStringList(_kSent, [...sent, name]);
      await _deliver('record_campaign_event', {
        'p_token': token,
        'p_event': name,
      });
    } catch (_) {}
  }

  /// Chamar a cada resposta registrada: dispara first_question na 1ª e ten_questions na 10ª (contagem local).
  Future<void> questionAnswered() async {
    try {
      if (!isAttributed) return;
      final n = _prefs.getInt(_kAnswers) ?? 0;
      if (n >= 10) return;
      await _prefs.setInt(_kAnswers, n + 1);
      if (n + 1 == 1) await event('first_question');
      if (n + 1 == 10) await event('ten_questions');
    } catch (_) {}
  }

  Future<void> _deliver(String fn, Map<String, Object?> params) async {
    if (await _send(fn, params)) return;
    final list = _prefs.getStringList(_kPending) ?? <String>[];
    if (list.length >= 20) return;
    await _prefs.setStringList(_kPending, [
      ...list,
      jsonEncode({'fn': fn, 'p': params}),
    ]);
  }

  Future<void> _flush() async {
    final list = _prefs.getStringList(_kPending);
    if (list == null || list.isEmpty) return;
    final rest = <String>[];
    for (final raw in list) {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final ok = await _send(
        m['fn'] as String,
        Map<String, Object?>.from(m['p'] as Map),
      );
      if (!ok) rest.add(raw);
    }
    await _prefs.setStringList(_kPending, rest);
  }

  String _newToken() {
    final b = List<int>.generate(16, (_) => _random.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  String _day(DateTime t) {
    final b = t.toUtc().subtract(const Duration(hours: 3));
    return '${b.year}-${b.month.toString().padLeft(2, '0')}-${b.day.toString().padLeft(2, '0')}';
  }

  static Future<String?> _defaultReferrer() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    final details = await PlayInstallReferrer.installReferrer;
    return details.installReferrer;
  }

  static Future<bool> _defaultSender(
    String fn,
    Map<String, Object?> params,
  ) async {
    try {
      final key = EnvConfig.supabasePublishableKey;
      final r = await http
          .post(
            Uri.parse('${EnvConfig.supabaseUrl}/rest/v1/rpc/$fn'),
            headers: {
              'apikey': key,
              'Authorization': 'Bearer $key',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(params),
          )
          .timeout(const Duration(seconds: 8));
      return r.statusCode >= 200 && r.statusCode < 300;
    } catch (_) {
      return false;
    }
  }
}

/// Atalho para os pontos de marco; null quando não registrado (testes, web).
CampaignAttribution? get campaignAttribution =>
    GetIt.I.isRegistered<CampaignAttribution>()
    ? GetIt.I<CampaignAttribution>()
    : null;
