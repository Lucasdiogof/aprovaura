import 'dart:async';

import 'package:aura/core/tts/speech_controller.dart';
import 'package:flutter_test/flutter_test.dart';

class _Engine implements SpeechEngine {
  bool voice = true;
  bool throws = false;
  final spoken = <String>[];
  int stops = 0;
  Completer<void>? _current;
  Completer<void>? gate; // segura speak até ser liberado

  @override
  Future<bool> prepare(String languageTag) async => voice;

  @override
  Future<void> speak(String text) async {
    if (throws) throw StateError('engine');
    spoken.add(text);
    final g = _current = gate;
    await g?.future;
  }

  @override
  Future<void> stop() async {
    stops++;
    final g = _current;
    if (g != null && !g.isCompleted) g.complete();
  }
}

void main() {
  late _Engine engine;
  late SpeechController c;
  setUp(() {
    engine = _Engine();
    c = SpeechController(engine);
  });

  test('lê até o fim e volta ao estado inicial', () async {
    final out = await c.toggle(key: 'q1', text: 'oi', languageTag: 'pt-BR');
    expect(out, SpeakOutcome.started);
    expect(engine.spoken, ['oi']);
    expect(c.activeKey, isNull);
  });

  test('segundo toque interrompe na hora', () async {
    engine.gate = Completer();
    final first = c.toggle(key: 'q1', text: 'oi', languageTag: 'pt-BR');
    await Future<void>.delayed(Duration.zero);
    expect(c.isSpeaking('q1'), isTrue);
    expect(
      await c.toggle(key: 'q1', text: 'oi', languageTag: 'pt-BR'),
      SpeakOutcome.stopped,
    );
    await first;
    expect(c.activeKey, isNull);
  });

  test('iniciar outra leitura corta a anterior: nunca duas vozes', () async {
    engine.gate = Completer();
    final first = c.toggle(key: 'q1', text: 'um', languageTag: 'pt-BR');
    await Future<void>.delayed(Duration.zero);
    engine.gate = null;
    final second = c.toggle(key: 'q2', text: 'dois', languageTag: 'pt-BR');
    await Future.wait([first, second]);
    expect(engine.spoken, ['um', 'dois']);
    expect(engine.stops, greaterThanOrEqualTo(1));
    expect(c.activeKey, isNull);
  });

  test('stop durante a preparação não fala', () async {
    final run = c.toggle(key: 'q1', text: 'oi', languageTag: 'pt-BR');
    await c.stop();
    expect(await run, SpeakOutcome.stopped);
    expect(engine.spoken, isEmpty);
  });

  test('texto longo é falado em pedaços e para entre eles', () async {
    final text = List.filled(400, 'Frase de teste número um.').join(' ');
    engine.gate = Completer();
    final run = c.toggle(key: 'q1', text: text, languageTag: 'pt-BR');
    await Future<void>.delayed(Duration.zero);
    await c.stop();
    await run;
    expect(engine.spoken.length, 1);
    expect(splitForSpeech(text).every((p) => p.length <= 3500), isTrue);
    expect(splitForSpeech(text).join(' ').length, closeTo(text.length, 50));
  });

  test('sem voz compatível', () async {
    engine.voice = false;
    expect(
      await c.toggle(key: 'q1', text: 'oi', languageTag: 'pt-BR'),
      SpeakOutcome.unavailable,
    );
    expect(c.activeKey, isNull);
  });

  test('erro do motor volta ao inicial sem travar', () async {
    engine.throws = true;
    expect(
      await c.toggle(key: 'q1', text: 'oi', languageTag: 'pt-BR'),
      SpeakOutcome.failed,
    );
    expect(c.activeKey, isNull);
  });
}
