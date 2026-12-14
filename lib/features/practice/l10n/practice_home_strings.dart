import 'package:aura/core/l10n/app_language.dart';

/// Textos dos cards de prática da Home (hero, banners, simulado, favoritos).
class PracticeHomeStrings {
  const PracticeHomeStrings(this.language);
  final AppLanguage language;

  String _t(String pt, String en, String es) => switch (language) {
    AppLanguage.portuguese => pt,
    AppLanguage.english => en,
    AppLanguage.spanish => es,
  };

  String get heading => _t(
    'Como você quer estudar?',
    'How do you want to study?',
    '¿Cómo quieres estudiar?',
  );

  String get quickBody => _t(
    'Questões variadas para treinar em poucos minutos.',
    'Mixed questions to train in just a few minutes.',
    'Preguntas variadas para entrenar en pocos minutos.',
  );
  String get quickCta => _t('Começar', 'Start', 'Empezar');

  String get errorsTagline => _t(
    'Transforme seus erros em aprendizado.',
    'Turn your mistakes into learning.',
    'Convierte tus errores en aprendizaje.',
  );
  String get errorsAllClear =>
      _t('Tudo em dia', 'All caught up', 'Todo al día');
  String get errorsAllClearBody => _t(
    'Nenhum erro pendente. Continue assim!',
    'No mistakes pending. Keep it up!',
    'Ningún error pendiente. ¡Sigue así!',
  );
  String errorsUnit(int n) => _t(
    n == 1 ? 'questão para revisar' : 'questões para revisar',
    n == 1 ? 'question to review' : 'questions to review',
    n == 1 ? 'pregunta para revisar' : 'preguntas para revisar',
  );

  String get flashcardsTagline => _t(
    'Revisão espaçada: o app lembra você na hora certa.',
    'Spaced repetition: the app reminds you at the right time.',
    'Repaso espaciado: la app te avisa en el momento justo.',
  );
  String flashcardsDue(int n) => _t(
    n == 1 ? '1 cartão para revisar hoje' : '$n cartões para revisar hoje',
    n == 1 ? '1 card to review today' : '$n cards to review today',
    n == 1 ? '1 tarjeta para repasar hoy' : '$n tarjetas para repasar hoy',
  );
  String get flashcardsUpToDate => _t(
    'Revisões de hoje em dia',
    'Today’s reviews are done',
    'Repasos de hoy al día',
  );
  String get flashcardsSoon => _t(
    'Novos cartões chegando em breve',
    'New cards coming soon',
    'Nuevas tarjetas muy pronto',
  );

  String get favoritesTitle => _t('Favoritos', 'Favorites', 'Favoritos');
  String favoritesCount(int n) => _t(
    n == 0 ? 'Nenhuma salva' : (n == 1 ? '1 salva' : '$n salvas'),
    n == 0 ? 'None saved' : '$n saved',
    n == 0 ? 'Ninguna guardada' : (n == 1 ? '1 guardada' : '$n guardadas'),
  );
  String get favoritesBody => _t(
    'Suas questões salvas',
    'Your saved questions',
    'Tus preguntas guardadas',
  );
}
