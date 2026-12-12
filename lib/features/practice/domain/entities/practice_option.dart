import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/mock_exam/l10n/mock_exam_strings.dart';

enum PracticeOption {
  quickPractice,
  reviewMistakes,
  flashcards,
  favorites,
  mockExam;

  IconData get icon => switch (this) {
    PracticeOption.quickPractice => Icons.bolt_outlined,
    PracticeOption.reviewMistakes => Icons.refresh_outlined,
    PracticeOption.flashcards => Icons.style_outlined,
    PracticeOption.favorites => Icons.bookmark_outline,
    PracticeOption.mockExam => Icons.assignment_outlined,
  };

  String title(AppLanguage language) => switch (this) {
    PracticeOption.quickPractice => switch (language) {
      AppLanguage.portuguese => 'Prática rápida',
      AppLanguage.english => 'Quick practice',
      AppLanguage.spanish => 'Práctica rápida',
    },
    PracticeOption.reviewMistakes => switch (language) {
      AppLanguage.portuguese => 'Revisar erros',
      AppLanguage.english => 'Review mistakes',
      AppLanguage.spanish => 'Revisar errores',
    },
    PracticeOption.flashcards => switch (language) {
      AppLanguage.portuguese => 'Flashcards',
      AppLanguage.english => 'Flashcards',
      AppLanguage.spanish => 'Tarjetas',
    },
    PracticeOption.favorites => switch (language) {
      AppLanguage.portuguese => 'Favoritos',
      AppLanguage.english => 'Favorites',
      AppLanguage.spanish => 'Favoritos',
    },
    PracticeOption.mockExam => MockExamStrings(language).homeTitle,
  };

  String description(AppLanguage language) => switch (this) {
    PracticeOption.quickPractice => switch (language) {
      AppLanguage.portuguese =>
        'Questões variadas para estudar por alguns minutos.',
      AppLanguage.english => 'Mixed questions to study for a few minutes.',
      AppLanguage.spanish =>
        'Preguntas variadas para estudiar por unos minutos.',
    },
    PracticeOption.reviewMistakes => switch (language) {
      AppLanguage.portuguese => 'Pratique novamente questões que você errou.',
      AppLanguage.english => 'Practice questions you got wrong again.',
      AppLanguage.spanish => 'Practica de nuevo las preguntas que erraste.',
    },
    PracticeOption.flashcards => switch (language) {
      AppLanguage.portuguese => 'Memorize com revisão espaçada.',
      AppLanguage.english => 'Memorize with spaced repetition.',
      AppLanguage.spanish => 'Memoriza con repaso espaciado.',
    },
    PracticeOption.favorites => switch (language) {
      AppLanguage.portuguese =>
        'Revise conteúdos e atividades que você salvou.',
      AppLanguage.english => 'Review content and activities you saved.',
      AppLanguage.spanish => 'Repasa contenidos y actividades que guardaste.',
    },
    PracticeOption.mockExam => MockExamStrings(language).homeDescription,
  };
}
