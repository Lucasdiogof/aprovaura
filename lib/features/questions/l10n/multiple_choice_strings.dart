import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/aurudo_reaction/domain/entities/aurudo_reaction_type.dart';
import 'package:aura/features/questions/presentation/quiz_result_tier.dart';

class MultipleChoiceStrings {
  const MultipleChoiceStrings(this.language);

  final AppLanguage language;

  String questionProgress(int current, int total) => switch (language) {
    AppLanguage.portuguese => 'Questão $current de $total',
    AppLanguage.english => 'Question $current of $total',
    AppLanguage.spanish => 'Pregunta $current de $total',
  };

  /// Shown when an answer could not reach the server (offline). Nothing is
  /// queued, so it must not read as "will sync later".
  String get answerNotSavedNotice => switch (language) {
    AppLanguage.portuguese =>
      'Não foi possível registrar esta resposta no seu progresso.',
    AppLanguage.english => 'Could not record this answer in your progress.',
    AppLanguage.spanish =>
      'No se pudo registrar esta respuesta en tu progreso.',
  };

  /// Offline: the answer is kept on the device and sent later.
  String get answerQueuedNotice => switch (language) {
    AppLanguage.portuguese =>
      'Sem conexão: resposta salva no aparelho. Será enviada ao seu '
          'progresso quando a conexão voltar.',
    AppLanguage.english =>
      'No connection: answer saved on this device. It will be added to '
          'your progress when you are back online.',
    AppLanguage.spanish =>
      'Sin conexión: respuesta guardada en el dispositivo. Se añadirá a tu '
          'progreso cuando vuelva la conexión.',
  };

  String get previousQuestion => switch (language) {
    AppLanguage.portuguese => 'Questão anterior',
    AppLanguage.english => 'Previous question',
    AppLanguage.spanish => 'Pregunta anterior',
  };

  String get exitStudy => switch (language) {
    AppLanguage.portuguese => 'Sair do estudo',
    AppLanguage.english => 'Exit study session',
    AppLanguage.spanish => 'Salir del estudio',
  };

  String get exitStudyDescription => switch (language) {
    AppLanguage.portuguese =>
      'As respostas já registradas permanecem no seu progresso. '
          'Você encerrará a sessão atual.',
    AppLanguage.english =>
      'Answers already recorded remain in your progress. '
          'This will end the current session.',
    AppLanguage.spanish =>
      'Las respuestas ya registradas se mantienen en tu progreso. '
          'Se cerrará la sesión actual.',
  };

  String get exitUntrackedStudyDescription => switch (language) {
    AppLanguage.portuguese => 'Você encerrará a sessão atual.',
    AppLanguage.english => 'This will end the current session.',
    AppLanguage.spanish => 'Se cerrará la sesión actual.',
  };

  String get continueStudy => switch (language) {
    AppLanguage.portuguese => 'Continuar estudando',
    AppLanguage.english => 'Keep studying',
    AppLanguage.spanish => 'Seguir estudiando',
  };

  String get savingAnswer => switch (language) {
    AppLanguage.portuguese => 'Registrando resposta…',
    AppLanguage.english => 'Saving answer…',
    AppLanguage.spanish => 'Guardando respuesta…',
  };

  String get nextButton => switch (language) {
    AppLanguage.portuguese => 'Próxima',
    AppLanguage.english => 'Next',
    AppLanguage.spanish => 'Siguiente',
  };

  String get seeResultButton => switch (language) {
    AppLanguage.portuguese => 'Ver resultado',
    AppLanguage.english => 'See result',
    AppLanguage.spanish => 'Ver resultado',
  };

  // Four tiers, not just "did well or not": a genuine 0% needs a neutral,
  // non-celebratory tone that a middling 40% doesn't.
  String finishedTitle(QuizResultTier tier) => switch (language) {
    AppLanguage.portuguese => switch (tier) {
      QuizResultTier.zero => 'Vamos tentar de novo?',
      QuizResultTier.developing => 'Continue praticando',
      QuizResultTier.good => 'Mandou bem!',
      QuizResultTier.excellent => 'Perfeito!',
    },
    AppLanguage.english => switch (tier) {
      QuizResultTier.zero => "Let's try again?",
      QuizResultTier.developing => 'Keep practicing',
      QuizResultTier.good => 'Nice work!',
      QuizResultTier.excellent => 'Perfect!',
    },
    AppLanguage.spanish => switch (tier) {
      QuizResultTier.zero => '¿Intentamos de nuevo?',
      QuizResultTier.developing => 'Sigue practicando',
      QuizResultTier.good => '¡Bien hecho!',
      QuizResultTier.excellent => '¡Perfecto!',
    },
  };

  String finishedSubtitle(QuizResultTier tier) => switch (language) {
    AppLanguage.portuguese => switch (tier) {
      QuizResultTier.zero =>
        'Essa atividade pegou pesado. Revise o conteúdo e tente novamente.',
      QuizResultTier.developing =>
        'Você acertou algumas questões. Continue praticando para evoluir.',
      QuizResultTier.good => 'Você está no caminho certo, continue assim.',
      QuizResultTier.excellent =>
        'Você acertou tudo! Atividade concluída com excelência.',
    },
    AppLanguage.english => switch (tier) {
      QuizResultTier.zero =>
        'That one was tough. Review the content and try again.',
      QuizResultTier.developing =>
        'You got some of them right. Keep practicing to improve.',
      QuizResultTier.good => "You're on the right track, keep it up.",
      QuizResultTier.excellent =>
        'You got everything right! Completed with excellence.',
    },
    AppLanguage.spanish => switch (tier) {
      QuizResultTier.zero =>
        'Esta actividad fue difícil. Repasa el contenido e intenta de '
            'nuevo.',
      QuizResultTier.developing =>
        'Acertaste algunas preguntas. Sigue practicando para mejorar.',
      QuizResultTier.good => 'Vas por buen camino, sigue así.',
      QuizResultTier.excellent =>
        '¡Acertaste todo! Actividad completada con excelencia.',
    },
  };

  // Finer than the four tiers: the message follows the actual percentage,
  // so 20%, 60% and 90% do not all read as "keep practicing" / "well done".
  int _band(int percent) => percent <= 0
      ? 0
      : percent < 30
      ? 1
      : percent < 50
      ? 2
      : percent < 70
      ? 3
      : percent < 90
      ? 4
      : percent < 100
      ? 5
      : 6;

  String resultTitle(int percent) => switch (language) {
    AppLanguage.portuguese => const [
      'Vamos tentar de novo?',
      'Ainda dá para evoluir',
      'Você está no caminho',
      'Bom progresso!',
      'Mandou bem!',
      'Quase perfeito!',
      'Perfeito!',
    ][_band(percent)],
    AppLanguage.english => const [
      "Let's try again?",
      'Room to grow',
      "You're getting there",
      'Good progress!',
      'Nice work!',
      'Almost perfect!',
      'Perfect!',
    ][_band(percent)],
    AppLanguage.spanish => const [
      '¿Intentamos de nuevo?',
      'Aún puedes mejorar',
      'Vas en camino',
      '¡Buen progreso!',
      '¡Bien hecho!',
      '¡Casi perfecto!',
      '¡Perfecto!',
    ][_band(percent)],
  };

  String resultSubtitle(int percent) => switch (language) {
    AppLanguage.portuguese => [
      'Essa atividade pegou pesado. Revise o conteúdo e tente novamente.',
      'Você acertou $percent%. Revise os erros e refaça: a evolução vem rápido.',
      'Você acertou $percent%. Estude os erros e você passa dessa faixa.',
      'Você acertou $percent%, mais da metade. Falta pouco para engrenar.',
      'Você acertou $percent%! Resultado sólido, continue assim.',
      'Você acertou $percent%. Falta só um passo para a perfeição.',
      'Você acertou tudo! Atividade concluída com excelência.',
    ][_band(percent)],
    AppLanguage.english => [
      'That one was tough. Review the content and try again.',
      'You got $percent%. Review the mistakes and retry: progress comes fast.',
      'You got $percent%. Study the mistakes and you will clear this level.',
      'You got $percent%, over half. Just a little more to get going.',
      'You got $percent%! A solid result, keep it up.',
      'You got $percent%. Only one step from perfect.',
      'You got everything right! Completed with excellence.',
    ][_band(percent)],
    AppLanguage.spanish => [
      'Esta actividad fue difícil. Repasa el contenido e intenta de nuevo.',
      'Acertaste $percent%. Repasa los errores y repite: el progreso llega rápido.',
      'Acertaste $percent%. Estudia los errores y superarás este nivel.',
      'Acertaste $percent%, más de la mitad. Falta poco para despegar.',
      '¡Acertaste $percent%! Un resultado sólido, sigue así.',
      'Acertaste $percent%. Solo un paso para la perfección.',
      '¡Acertaste todo! Actividad completada con excelencia.',
    ][_band(percent)],
  };

  // The reaction resolver may pick a secondary achievement (level up,
  // streak, daily goal) as the MAIN reaction instead of the plain tier --
  // those get their own short headline; every other reaction reuses
  // finishedTitle(tier), the same copy the result screen always had.
  String reactionHeadline(
    AurudoReactionType type,
    QuizResultTier tier, {
    int? percent,
  }) => switch (type) {
    AurudoReactionType.levelUp => switch (language) {
      AppLanguage.portuguese => 'Subiu de nível!',
      AppLanguage.english => 'Level up!',
      AppLanguage.spanish => '¡Subiste de nivel!',
    },
    AurudoReactionType.streakMilestone => switch (language) {
      AppLanguage.portuguese => 'Sequência em dia!',
      AppLanguage.english => 'Streak going strong!',
      AppLanguage.spanish => '¡Racha en marcha!',
    },
    AurudoReactionType.dailyGoalComplete => switch (language) {
      AppLanguage.portuguese => 'Meta batida!',
      AppLanguage.english => 'Goal reached!',
      AppLanguage.spanish => '¡Meta alcanzada!',
    },
    _ => percent == null ? finishedTitle(tier) : resultTitle(percent),
  };

  String levelUpBadge(int level) => switch (language) {
    AppLanguage.portuguese => 'Nível $level',
    AppLanguage.english => 'Level $level',
    AppLanguage.spanish => 'Nivel $level',
  };

  String streakMilestoneBadge(int days) => switch (language) {
    AppLanguage.portuguese => '$days dias seguidos',
    AppLanguage.english => '$days-day streak',
    AppLanguage.spanish => '$days días seguidos',
  };

  String get dailyGoalBadge => switch (language) {
    AppLanguage.portuguese => 'Meta batida',
    AppLanguage.english => 'Goal reached',
    AppLanguage.spanish => 'Meta alcanzada',
  };

  String get correctionTitle => switch (language) {
    AppLanguage.portuguese => 'Revisão concluída!',
    AppLanguage.english => 'Review complete!',
    AppLanguage.spanish => '¡Revisión completada!',
  };

  String correctionSubtitle(int totalCount) => switch (language) {
    AppLanguage.portuguese =>
      totalCount == 1
          ? 'Você revisou 1 questão que tinha errado antes.'
          : 'Você revisou $totalCount questões que tinha errado antes.',
    AppLanguage.english =>
      totalCount == 1
          ? 'You reviewed 1 question you had gotten wrong before.'
          : 'You reviewed $totalCount questions you had gotten wrong before.',
    AppLanguage.spanish =>
      totalCount == 1
          ? 'Revisaste 1 pregunta que habías errado antes.'
          : 'Revisaste $totalCount preguntas que habías errado antes.',
  };

  String get finishedCorrectLabel => switch (language) {
    AppLanguage.portuguese => 'corretas',
    AppLanguage.english => 'correct',
    AppLanguage.spanish => 'correctas',
  };

  String get finishedScoreLabel => switch (language) {
    AppLanguage.portuguese => 'de aproveitamento',
    AppLanguage.english => 'score',
    AppLanguage.spanish => 'de aciertos',
  };

  String get continueButton => switch (language) {
    AppLanguage.portuguese => 'Continuar',
    AppLanguage.english => 'Continue',
    AppLanguage.spanish => 'Continuar',
  };

  String get finishedRetryButton => switch (language) {
    AppLanguage.portuguese => 'Refazer atividade',
    AppLanguage.english => 'Redo activity',
    AppLanguage.spanish => 'Repetir actividad',
  };

  String get retryButton => switch (language) {
    AppLanguage.portuguese => 'Tentar novamente',
    AppLanguage.english => 'Try again',
    AppLanguage.spanish => 'Intentar de nuevo',
  };

  String get exitButton => switch (language) {
    AppLanguage.portuguese => 'Sair',
    AppLanguage.english => 'Exit',
    AppLanguage.spanish => 'Salir',
  };

  String get reviewMistakesButton => switch (language) {
    AppLanguage.portuguese => 'Revisar erros',
    AppLanguage.english => 'Review mistakes',
    AppLanguage.spanish => 'Revisar errores',
  };

  String get backButton => switch (language) {
    AppLanguage.portuguese => 'Voltar',
    AppLanguage.english => 'Back',
    AppLanguage.spanish => 'Volver',
  };

  String get reportQuestionTitle => switch (language) {
    AppLanguage.portuguese => 'Reportar esta questão?',
    AppLanguage.english => 'Report this question?',
    AppLanguage.spanish => '¿Reportar esta pregunta?',
  };

  String get reportQuestionDescription => switch (language) {
    AppLanguage.portuguese =>
      'Avise que algo parece errado ou confuso aqui. Vamos revisar.',
    AppLanguage.english =>
      'Let us know something looks wrong or confusing here. We\'ll take a look.',
    AppLanguage.spanish =>
      'Avísanos si algo parece incorrecto o confuso aquí. Lo revisaremos.',
  };

  String get reportQuestionConfirm => switch (language) {
    AppLanguage.portuguese => 'Reportar',
    AppLanguage.english => 'Report',
    AppLanguage.spanish => 'Reportar',
  };

  String get reportQuestionCancel => switch (language) {
    AppLanguage.portuguese => 'Cancelar',
    AppLanguage.english => 'Cancel',
    AppLanguage.spanish => 'Cancelar',
  };

  String get reportQuestionThanks => switch (language) {
    AppLanguage.portuguese => 'Obrigado! Vamos revisar essa questão.',
    AppLanguage.english => "Thanks! We'll take a look at this question.",
    AppLanguage.spanish => '¡Gracias! Vamos a revisar esta pregunta.',
  };

  String get reportQuestionFailed => switch (language) {
    AppLanguage.portuguese => 'Não deu para enviar o report agora.',
    AppLanguage.english => "Couldn't send the report right now.",
    AppLanguage.spanish => 'No se pudo enviar el reporte ahora.',
  };
}
