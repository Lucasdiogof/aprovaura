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
  String get quickShort => _t(
    'Questões variadas em minutos',
    'Mixed questions in minutes',
    'Preguntas variadas en minutos',
  );
  String get quickTitle => _t('Treine agora', 'Train now', 'Entrena ahora');
  String get quickCta => _t('Começar', 'Start', 'Empezar');
  String get reviewNow => _t('Revisar agora', 'Review now', 'Repasar ahora');

  String get errorsTagline => _t(
    'Transforme seus erros em aprendizado.',
    'Turn your mistakes into learning.',
    'Convierte tus errores en aprendizaje.',
  );
  String get errorsAllClear =>
      _t('Tudo em dia', 'All caught up', 'Todo al día');
  String errorsUnit(int n) => _t(
    n == 1 ? 'questão para revisar' : 'questões para revisar',
    n == 1 ? 'question to review' : 'questions to review',
    n == 1 ? 'pregunta para revisar' : 'preguntas para revisar',
  );
  String errorsShort(int n) =>
      _t('$n para revisar', '$n to review', '$n para repasar');

  String get flashcardsTagline => _t(
    'Revisão espaçada: o app lembra você na hora certa.',
    'Spaced repetition: the app reminds you at the right time.',
    'Repaso espaciado: la app te avisa en el momento justo.',
  );
  String get flashcardsSpaced => _t(
    'Memorize com revisão espaçada',
    'Memorize with spaced repetition',
    'Memoriza con repaso espaciado',
  );
  String flashcardsUnit(int n) => _t(
    n == 1 ? 'cartão para revisar hoje' : 'cartões para revisar hoje',
    n == 1 ? 'card to review today' : 'cards to review today',
    n == 1 ? 'tarjeta para repasar hoy' : 'tarjetas para repasar hoy',
  );
  String flashcardsDueShort(int n) =>
      _t('$n para revisar hoje', '$n to review today', '$n para repasar hoy');
  String get flashcardsUpToDate =>
      _t('Revisões em dia', 'Reviews up to date', 'Repasos al día');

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
