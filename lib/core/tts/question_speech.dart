import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/tts/speech_text_normalizer.dart';

/// Texto lido de uma questão: enunciado e alternativas na ordem exibida.
/// Nunca inclui gabarito nem explicação.
String composeQuestionSpeech({
  required String prompt,
  required List<String> options,
  required AppLanguage language,
  int? correctIndex,
  String? explanation,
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
    // Só depois de responder: quem chama passa o gabarito e a explicação.
    if (correctIndex != null &&
        correctIndex >= 0 &&
        correctIndex < options.length)
      switch (language) {
        AppLanguage.portuguese =>
          'Resposta correta: alternativa ${String.fromCharCode(65 + correctIndex)}.',
        AppLanguage.english =>
          'Correct answer: option ${String.fromCharCode(65 + correctIndex)}.',
        AppLanguage.spanish =>
          'Respuesta correcta: alternativa ${String.fromCharCode(65 + correctIndex)}.',
      },
    if (correctIndex != null && explanation != null) n.normalize(explanation),
  ];
  return parts.where((p) => p.isNotEmpty).join('\n');
}

String speechLanguageTag(AppLanguage language) => switch (language) {
  AppLanguage.portuguese => 'pt-BR',
  AppLanguage.english => 'en-US',
  AppLanguage.spanish => 'es-ES',
};
