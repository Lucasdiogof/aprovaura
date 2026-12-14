import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/tts/speech_text_normalizer.dart';

/// Texto lido de uma questão: enunciado e alternativas na ordem exibida.
/// Nunca inclui gabarito nem explicação.
String composeQuestionSpeech({
  required String prompt,
  required List<String> options,
  required AppLanguage language,
}) {
  final n = SpeechTextNormalizer(language);
  final word = switch (language) {
    AppLanguage.english => 'Option',
    _ => 'Alternativa',
  };
  final parts = [
    n.normalize(prompt),
    for (var i = 0; i < options.length; i++)
      '$word ${String.fromCharCode(65 + i)}. ${n.normalize(options[i])}',
  ];
  return parts.where((p) => p.isNotEmpty).join('\n');
}

String speechLanguageTag(AppLanguage language) => switch (language) {
  AppLanguage.portuguese => 'pt-BR',
  AppLanguage.english => 'en-US',
  AppLanguage.spanish => 'es-ES',
};
