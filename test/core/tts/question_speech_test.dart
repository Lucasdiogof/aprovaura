import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/tts/question_speech.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lê enunciado e alternativas na ordem exibida, sem gabarito', () {
    final t = composeQuestionSpeech(
      prompt: 'Quanto é 2²?',
      options: ['4', '8', '16', '32', '64'],
      language: AppLanguage.portuguese,
    );
    expect(t.split('\n').first, 'Quanto é 2 ao quadrado?');
    expect(t, contains('Alternativa A. 4'));
    expect(t, contains('Alternativa E. 64'));
    expect(t.indexOf('Alternativa B'), lessThan(t.indexOf('Alternativa C')));
  });

  test('quatro alternativas não inventam a E', () {
    final t = composeQuestionSpeech(
      prompt: 'x',
      options: ['a', 'b', 'c', 'd'],
      language: AppLanguage.english,
    );
    expect(t, contains('Option D.'));
    expect(t, isNot(contains('Option E')));
  });

  test('imagem sem texto alternativo não gera descrição', () {
    final t = composeQuestionSpeech(
      prompt: 'Observe ![](x.png) a figura.',
      options: ['sim'],
      language: AppLanguage.portuguese,
    );
    expect(t, isNot(contains('imagem')));
  });

  test('etiqueta de idioma', () {
    expect(speechLanguageTag(AppLanguage.spanish), 'es-ES');
  });
}
