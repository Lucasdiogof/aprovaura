import 'package:aura/core/l10n/app_language.dart';

class HomeStrings {
  const HomeStrings(this.language);

  final AppLanguage language;

  /// "Bom dia" / "Boa tarde" / "Boa noite", by the device's current hour --
  /// the hero's context line, above the name. No name and no punctuation:
  /// the name carries its own line and weight.
  String timeGreeting({DateTime? now}) {
    final hour = (now ?? DateTime.now()).hour;
    return switch (hour) {
      >= 5 && < 12 => switch (language) {
        AppLanguage.portuguese => 'Bom dia',
        AppLanguage.english => 'Good morning',
        AppLanguage.spanish => 'Buenos días',
      },
      >= 12 && < 18 => switch (language) {
        AppLanguage.portuguese => 'Boa tarde',
        AppLanguage.english => 'Good afternoon',
        AppLanguage.spanish => 'Buenas tardes',
      },
      _ => switch (language) {
        AppLanguage.portuguese => 'Boa noite',
        AppLanguage.english => 'Good evening',
        AppLanguage.spanish => 'Buenas noches',
      },
    };
  }

  /// The hero's subtitle -- a low-key nudge to start, not a motivational
  /// slogan and not a repeat of [homeActionsHeading] below it.
  String get homeSubtitle => switch (language) {
    AppLanguage.portuguese => 'Pronto para avançar mais um pouco?',
    AppLanguage.english => 'Ready to make a little more progress?',
    AppLanguage.spanish => '¿Listo para avanzar un poco más?',
  };

  /// Heading right above the practice shortcuts (quick practice, review
  /// mistakes, favorites, mock exam) -- deliberately a different question
  /// from [homeSubtitle] so the two don't read as the same line twice.
  String get homeActionsHeading => switch (language) {
    AppLanguage.portuguese => 'Como você quer estudar?',
    AppLanguage.english => 'How do you want to study?',
    AppLanguage.spanish => '¿Cómo quieres estudiar?',
  };

  String streakDaysCount(int days) => switch (language) {
    AppLanguage.portuguese =>
      days == 0
          ? 'Comece sua sequência'
          : 'Sequência de $days ${days == 1 ? 'dia' : 'dias'} estudando',
    AppLanguage.english =>
      days == 0 ? 'Start your streak' : '$days-day study streak',
    AppLanguage.spanish =>
      days == 0
          ? 'Empieza tu racha'
          : 'Racha de $days ${days == 1 ? 'día' : 'días'} estudiando',
  };

  String get streakSubtitle => switch (language) {
    AppLanguage.portuguese =>
      'Faça uma atividade hoje para manter sua sequência!',
    AppLanguage.english => 'Complete an activity today to keep your streak!',
    AppLanguage.spanish =>
      '¡Completa una actividad hoy para mantener tu racha!',
  };

  /// Today already counts: celebrates the habit, never closes the day.
  String streakDoneTodaySubtitle(int days) => switch (language) {
    AppLanguage.portuguese => switch (days) {
      <= 1 => 'Um ótimo começo para o seu hábito de estudo.',
      < 7 => 'Você está mantendo sua sequência de estudos.',
      < 30 => 'Seu ritmo está consistente.',
      _ => 'Sua consistência está fazendo a diferença.',
    },
    AppLanguage.english => switch (days) {
      <= 1 => 'A great start to your study habit.',
      < 7 => "You're keeping your study streak going.",
      < 30 => 'Your rhythm is consistent.',
      _ => 'Your consistency is making a difference.',
    },
    AppLanguage.spanish => switch (days) {
      <= 1 => 'Un gran comienzo para tu hábito de estudio.',
      < 7 => 'Estás manteniendo tu racha de estudio.',
      < 30 => 'Tu ritmo es constante.',
      _ => 'Tu constancia está marcando la diferencia.',
    },
  };

  String get chooseSubjectHeading => switch (language) {
    AppLanguage.portuguese => 'Escolha uma matéria',
    AppLanguage.english => 'Choose a subject',
    AppLanguage.spanish => 'Elige una materia',
  };

  String get dailyGoalTitle => switch (language) {
    AppLanguage.portuguese => 'Meta de hoje',
    AppLanguage.english => "Today's goal",
    AppLanguage.spanish => 'Meta de hoy',
  };

  String dailyGoalProgress(int answered, int target) => switch (language) {
    AppLanguage.portuguese => '$answered / $target questões',
    AppLanguage.english => '$answered / $target questions',
    AppLanguage.spanish => '$answered / $target preguntas',
  };

  /// Goal met: the day's real count stands alone, the target goes below it.
  String dailyGoalDoneCount(int answered) => switch (language) {
    AppLanguage.portuguese =>
      answered == 1 ? '1 questão hoje' : '$answered questões hoje',
    AppLanguage.english =>
      answered == 1 ? '1 question today' : '$answered questions today',
    AppLanguage.spanish =>
      answered == 1 ? '1 pregunta hoy' : '$answered preguntas hoy',
  };

  String dailyGoalTargetLine(int target) => switch (language) {
    AppLanguage.portuguese => 'Meta de $target questões',
    AppLanguage.english => 'Goal: $target questions',
    AppLanguage.spanish => 'Meta de $target preguntas',
  };

  /// Under the count once the goal is passed. [times] is the whole number
  /// of targets reached: 1 means "passed it", 2 "doubled" and so on.
  String dailyGoalExceeded(int times) => switch (language) {
    AppLanguage.portuguese => switch (times) {
      <= 1 => 'Você passou da meta de hoje!',
      2 => 'Você dobrou a meta de hoje!',
      3 => 'Você triplicou a meta de hoje!',
      4 => 'Você quadruplicou a meta de hoje!',
      5 => 'Você quintuplicou a meta de hoje!',
      6 => 'Você sextuplicou a meta de hoje!',
      _ => 'Você fez $times vezes a meta de hoje!',
    },
    AppLanguage.english => switch (times) {
      <= 1 => "You went past today's goal!",
      2 => "You doubled today's goal!",
      3 => "You tripled today's goal!",
      4 => "You quadrupled today's goal!",
      5 => "You quintupled today's goal!",
      6 => "You sextupled today's goal!",
      _ => "You did $times times today's goal!",
    },
    AppLanguage.spanish => switch (times) {
      <= 1 => '¡Superaste la meta de hoy!',
      2 => '¡Duplicaste la meta de hoy!',
      3 => '¡Triplicaste la meta de hoy!',
      4 => '¡Cuadruplicaste la meta de hoy!',
      5 => '¡Quintuplicaste la meta de hoy!',
      6 => '¡Sextuplicaste la meta de hoy!',
      _ => '¡Hiciste $times veces la meta de hoy!',
    },
  };

  String get dailyGoalCompleteBadge => switch (language) {
    AppLanguage.portuguese => 'Meta batida!',
    AppLanguage.english => 'Goal reached!',
    AppLanguage.spanish => '¡Meta cumplida!',
  };

  String get navHome => switch (language) {
    AppLanguage.portuguese => 'Início',
    AppLanguage.english => 'Home',
    AppLanguage.spanish => 'Inicio',
  };

  String get navPractice => switch (language) {
    AppLanguage.portuguese => 'Praticar',
    AppLanguage.english => 'Practice',
    AppLanguage.spanish => 'Practicar',
  };

  String get navProfile => switch (language) {
    AppLanguage.portuguese => 'Perfil',
    AppLanguage.english => 'Profile',
    AppLanguage.spanish => 'Perfil',
  };
}
