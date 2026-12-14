import 'package:flutter/foundation.dart';

enum SpeakOutcome { started, stopped, unavailable, failed }

/// Motor de voz. [speak] termina quando a fala acaba ou é interrompida.
abstract class SpeechEngine {
  /// Ajusta o idioma; false se o aparelho não tem voz compatível.
  Future<bool> prepare(String languageTag);
  Future<void> speak(String text);
  Future<void> stop();
}

/// Divide [text] em pedaços de até [max] caracteres (limite do sintetizador
/// do Android é ~4000), quebrando em fim de frase quando possível.
List<String> splitForSpeech(String text, {int max = 3500}) {
  final out = <String>[];
  var rest = text.trim();
  while (rest.length > max) {
    var cut = rest.lastIndexOf(RegExp(r'[.!?;:]\s'), max);
    if (cut < max ~/ 2) cut = rest.lastIndexOf(' ', max);
    if (cut <= 0) cut = max;
    out.add(rest.substring(0, cut + 1).trim());
    rest = rest.substring(cut + 1).trim();
  }
  if (rest.isNotEmpty) out.add(rest);
  return out;
}

/// Uma leitura por vez em todo o app. Cada leitura tem uma chave (a questão);
/// iniciar outra ou chamar [stop] invalida a anterior.
class SpeechController extends ChangeNotifier {
  SpeechController(this._engine);

  final SpeechEngine _engine;
  String? _activeKey;
  int _generation = 0;

  String? get activeKey => _activeKey;
  bool isSpeaking(String key) => _activeKey == key;

  Future<SpeakOutcome> toggle({
    required String key,
    required String text,
    required String languageTag,
  }) async {
    if (_activeKey == key) {
      await stop();
      return SpeakOutcome.stopped;
    }
    final mine = ++_generation;
    final hadActive = _activeKey != null;
    _activeKey = key;
    notifyListeners();
    try {
      if (hadActive) await _engine.stop();
      if (mine != _generation) return SpeakOutcome.stopped;
      if (!await _engine.prepare(languageTag)) {
        _finish(mine);
        return SpeakOutcome.unavailable;
      }
      for (final chunk in splitForSpeech(text)) {
        if (mine != _generation) return SpeakOutcome.stopped;
        await _engine.speak(chunk);
      }
      _finish(mine);
      return SpeakOutcome.started;
    } catch (_) {
      _finish(mine);
      return SpeakOutcome.failed;
    }
  }

  Future<void> stop() async {
    _generation++;
    if (_activeKey != null) {
      _activeKey = null;
      notifyListeners();
    }
    try {
      await _engine.stop();
    } catch (_) {}
  }

  void _finish(int mine) {
    if (mine != _generation) return;
    _activeKey = null;
    notifyListeners();
  }
}
