import 'package:aura/core/l10n/app_language.dart';

/// Textos da integração de Teoria e Trilhas com matérias, tópicos e Home.
class LearningStrings {
  const LearningStrings(this.language);

  final AppLanguage language;

  String get tabQuestions => switch (language) {
    AppLanguage.portuguese => 'Questões',
    AppLanguage.english => 'Questions',
    AppLanguage.spanish => 'Preguntas',
  };

  String get tabTheory => switch (language) {
    AppLanguage.portuguese => 'Teoria',
    AppLanguage.english => 'Theory',
    AppLanguage.spanish => 'Teoría',
  };

  String get tabTrails => switch (language) {
    AppLanguage.portuguese => 'Trilhas',
    AppLanguage.english => 'Trails',
    AppLanguage.spanish => 'Rutas',
  };

  String get topicTheory => switch (language) {
    AppLanguage.portuguese => 'Teoria deste tópico',
    AppLanguage.english => 'Theory for this topic',
    AppLanguage.spanish => 'Teoría de este tema',
  };

  String get exploreTrailsTitle => switch (language) {
    AppLanguage.portuguese => 'Trilhas de estudo',
    AppLanguage.english => 'Study trails',
    AppLanguage.spanish => 'Rutas de estudio',
  };

  String get exploreTrailsBody => switch (language) {
    AppLanguage.portuguese => 'Aprenda, pratique e revise em ordem.',
    AppLanguage.english => 'Learn, practice and review in order.',
    AppLanguage.spanish => 'Aprende, practica y repasa en orden.',
  };

  String get practiceEmpty => switch (language) {
    AppLanguage.portuguese => 'Ainda não há questões para este tópico.',
    AppLanguage.english => 'There are no questions for this topic yet.',
    AppLanguage.spanish => 'Aún no hay preguntas para este tema.',
  };
}
