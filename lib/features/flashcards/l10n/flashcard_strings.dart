import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';

class FlashcardStrings {
  const FlashcardStrings(this.language);
  final AppLanguage language;

  String _t(String pt, String en, String es) => switch (language) {
    AppLanguage.portuguese => pt,
    AppLanguage.english => en,
    AppLanguage.spanish => es,
  };
  String get title => _t('Memorizar', 'Memorize', 'Memorizar');
  String get front => _t('Frente', 'Front', 'Anverso');
  String get back => _t('Resposta', 'Answer', 'Respuesta');
  String get reveal => _t('Revelar resposta', 'Reveal answer', 'Mostrar respuesta');
  String get hint => _t('Dica', 'Hint', 'Pista');
  String get rating => _t('Como foi lembrar?', 'How well did you remember?', '¿Cómo te fue al recordar?');
  String get retry => _t('Tentar novamente', 'Try again', 'Intentar de nuevo');
  String get loading => _t('Carregando cartões', 'Loading cards', 'Cargando tarjetas');
  String get empty => _t('Nenhum cartão disponível agora.', 'No cards available now.', 'No hay tarjetas disponibles ahora.');
  String get done => _t('Sessão concluída!', 'Session complete!', '¡Sesión completada!');
  String get fallback => _t('Disponível em português', 'Available in Portuguese', 'Disponible en portugués');
  String count(int n) => _t('$n cartões revisados', '$n cards reviewed', '$n tarjetas repasadas');
  String grade(FlashcardGrade g) => switch (g) {
    FlashcardGrade.again => _t('Errei', 'Again', 'Otra vez'),
    FlashcardGrade.hard => _t('Difícil', 'Hard', 'Difícil'),
    FlashcardGrade.good => _t('Bom', 'Good', 'Bien'),
    FlashcardGrade.easy => _t('Fácil', 'Easy', 'Fácil'),
  };
  String interval(Duration d) => d.inDays >= 1
      ? '${d.inDays} d'
      : '${d.inMinutes} min';
}
