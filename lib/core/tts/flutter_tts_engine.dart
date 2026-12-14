import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:aura/core/tts/speech_controller.dart';

/// Voz nativa do aparelho. Criada só no primeiro uso; na Web não é usada.
class FlutterTtsEngine implements SpeechEngine {
  FlutterTts? _tts;

  Future<FlutterTts> _ready() async {
    final existing = _tts;
    if (existing != null) return existing;
    final tts = FlutterTts();
    await tts.awaitSpeakCompletion(true);
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await tts.setSharedInstance(true);
      // "playback" fala mesmo com o botão de silencioso ligado.
      await tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
        IosTextToSpeechAudioCategoryOptions.duckOthers,
      ], IosTextToSpeechAudioMode.spokenAudio);
    }
    return _tts = tts;
  }

  @override
  Future<bool> prepare(String languageTag) async {
    final tts = await _ready();
    final ok = await tts.isLanguageAvailable(languageTag);
    if (ok != true && ok != 1) return false;
    await tts.setLanguage(languageTag);
    return true;
  }

  @override
  Future<void> speak(String text) async => (await _ready()).speak(text);

  @override
  Future<void> stop() async => _tts?.stop();
}

/// Instância única do app: garante uma voz por vez em todas as telas.
final SpeechController sharedSpeech = SpeechController(FlutterTtsEngine());
