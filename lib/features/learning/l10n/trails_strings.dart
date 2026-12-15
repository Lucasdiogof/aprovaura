import 'package:aura/core/error/failures.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';

class TrailsStrings {
  const TrailsStrings(this.language);

  final AppLanguage language;

  String get listTitle => switch (language) {
    AppLanguage.portuguese => 'Trilhas de estudo',
    AppLanguage.english => 'Study trails',
    AppLanguage.spanish => 'Rutas de estudio',
  };

  String get sectionInProgress => switch (language) {
    AppLanguage.portuguese => 'Em andamento',
    AppLanguage.english => 'In progress',
    AppLanguage.spanish => 'En curso',
  };

  String get sectionAvailable => switch (language) {
    AppLanguage.portuguese => 'Disponíveis',
    AppLanguage.english => 'Available',
    AppLanguage.spanish => 'Disponibles',
  };

  String get stepCompleted => switch (language) {
    AppLanguage.portuguese => 'Etapa concluída',
    AppLanguage.english => 'Step completed',
    AppLanguage.spanish => 'Etapa completada',
  };

  String get nextStepButton => switch (language) {
    AppLanguage.portuguese => 'Próxima etapa',
    AppLanguage.english => 'Next step',
    AppLanguage.spanish => 'Siguiente etapa',
  };

  String get trailFinished => switch (language) {
    AppLanguage.portuguese => 'Você concluiu esta trilha. Parabéns!',
    AppLanguage.english => 'You finished this track. Congratulations!',
    AppLanguage.spanish => 'Completaste esta ruta. ¡Felicidades!',
  };

  String get sectionOtherCategories => switch (language) {
    AppLanguage.portuguese => 'Outras categorias',
    AppLanguage.english => 'Other categories',
    AppLanguage.spanish => 'Otras categorías',
  };

  String get sectionCompleted => switch (language) {
    AppLanguage.portuguese => 'Concluídas',
    AppLanguage.english => 'Completed',
    AppLanguage.spanish => 'Completadas',
  };

  String categoryLabel(String category) => switch (category) {
    'enem' => 'ENEM',
    'vestibular' => switch (language) {
      AppLanguage.portuguese => 'Vestibular',
      AppLanguage.english => 'University entrance',
      AppLanguage.spanish => 'Vestibular',
    },
    'concurso' => switch (language) {
      AppLanguage.portuguese => 'Concurso',
      AppLanguage.english => 'Civil service exam',
      AppLanguage.spanish => 'Concurso público',
    },
    _ => category,
  };

  String stepCount(int n) => switch (language) {
    AppLanguage.portuguese => n == 1 ? '1 etapa' : '$n etapas',
    AppLanguage.english => n == 1 ? '1 step' : '$n steps',
    AppLanguage.spanish => n == 1 ? '1 etapa' : '$n etapas',
  };

  String minutes(int n) => switch (language) {
    AppLanguage.portuguese => '~$n min',
    AppLanguage.english => '~$n min',
    AppLanguage.spanish => '~$n min',
  };

  String progressOf(int done, int total) => switch (language) {
    AppLanguage.portuguese => '$done de $total etapas',
    AppLanguage.english => '$done of $total steps',
    AppLanguage.spanish => '$done de $total etapas',
  };

  String get emptyTitle => switch (language) {
    AppLanguage.portuguese => 'Nenhuma trilha por aqui ainda',
    AppLanguage.english => 'No trails here yet',
    AppLanguage.spanish => 'Aún no hay rutas aquí',
  };

  String get emptyBody => switch (language) {
    AppLanguage.portuguese =>
      'Ainda não há trilhas publicadas para este conteúdo. '
          'Você pode seguir estudando pelas questões e fichas.',
    AppLanguage.english =>
      'There are no published trails for this content yet. '
          'You can keep studying with questions and sheets.',
    AppLanguage.spanish =>
      'Todavía no hay rutas publicadas para este contenido. '
          'Puedes seguir estudiando con preguntas y fichas.',
  };

  String get errorTitle => switch (language) {
    AppLanguage.portuguese => 'Não foi possível carregar as trilhas',
    AppLanguage.english => 'Could not load the trails',
    AppLanguage.spanish => 'No se pudieron cargar las rutas',
  };

  String get errorBody => switch (language) {
    AppLanguage.portuguese => 'Verifique sua conexão e tente novamente.',
    AppLanguage.english => 'Check your connection and try again.',
    AppLanguage.spanish => 'Verifica tu conexión e inténtalo de nuevo.',
  };

  String get retry => switch (language) {
    AppLanguage.portuguese => 'Tentar novamente',
    AppLanguage.english => 'Try again',
    AppLanguage.spanish => 'Intentar de nuevo',
  };

  String get offlineBanner => switch (language) {
    AppLanguage.portuguese => 'Sem conexão. Mostrando o conteúdo salvo.',
    AppLanguage.english => 'Offline. Showing saved content.',
    AppLanguage.spanish => 'Sin conexión. Mostrando el contenido guardado.',
  };

  String get selectTrail => switch (language) {
    AppLanguage.portuguese => 'Selecione uma trilha para ver os detalhes.',
    AppLanguage.english => 'Select a trail to see its details.',
    AppLanguage.spanish => 'Selecciona una ruta para ver los detalles.',
  };

  // ---- detalhe ----

  String get goalsTitle => switch (language) {
    AppLanguage.portuguese => 'Objetivos',
    AppLanguage.english => 'Goals',
    AppLanguage.spanish => 'Objetivos',
  };

  String get coversTitle => switch (language) {
    AppLanguage.portuguese => 'Conteúdos abrangidos',
    AppLanguage.english => 'Content covered',
    AppLanguage.spanish => 'Contenidos abarcados',
  };

  String get journeyTitle => switch (language) {
    AppLanguage.portuguese => 'Jornada',
    AppLanguage.english => 'Journey',
    AppLanguage.spanish => 'Recorrido',
  };

  String get nextTitle => switch (language) {
    AppLanguage.portuguese => 'Próxima atividade',
    AppLanguage.english => 'Next activity',
    AppLanguage.spanish => 'Próxima actividad',
  };

  String get start => switch (language) {
    AppLanguage.portuguese => 'Iniciar trilha',
    AppLanguage.english => 'Start trail',
    AppLanguage.spanish => 'Iniciar ruta',
  };

  String get continueLabel => switch (language) {
    AppLanguage.portuguese => 'Continuar',
    AppLanguage.english => 'Continue',
    AppLanguage.spanish => 'Continuar',
  };

  String get trailCompleted => switch (language) {
    AppLanguage.portuguese =>
      'Trilha concluída. Você pode revisar qualquer etapa.',
    AppLanguage.english => 'Trail completed. You can review any step.',
    AppLanguage.spanish => 'Ruta completada. Puedes repasar cualquier etapa.',
  };

  String newSteps(int n) => switch (language) {
    AppLanguage.portuguese => n == 1 ? '1 etapa nova' : '$n etapas novas',
    AppLanguage.english => n == 1 ? '1 new step' : '$n new steps',
    AppLanguage.spanish => n == 1 ? '1 etapa nueva' : '$n etapas nuevas',
  };

  String get localeFallback => switch (language) {
    AppLanguage.portuguese =>
      'Esta trilha ainda não está no seu idioma. Mostrando em português.',
    AppLanguage.english =>
      'This trail is not available in your language yet. Showing it in Portuguese.',
    AppLanguage.spanish =>
      'Esta ruta aún no está en tu idioma. Se muestra en portugués.',
  };

  String stepNumber(int position) => switch (language) {
    AppLanguage.portuguese => 'Etapa $position',
    AppLanguage.english => 'Step $position',
    AppLanguage.spanish => 'Etapa $position',
  };

  String kindLabel(StepKind kind) => switch (kind) {
    StepKind.theory => switch (language) {
      AppLanguage.portuguese => 'Teoria',
      AppLanguage.english => 'Theory',
      AppLanguage.spanish => 'Teoría',
    },
    StepKind.practice => switch (language) {
      AppLanguage.portuguese => 'Prática',
      AppLanguage.english => 'Practice',
      AppLanguage.spanish => 'Práctica',
    },
    StepKind.mixed => switch (language) {
      AppLanguage.portuguese => 'Teoria e prática',
      AppLanguage.english => 'Theory and practice',
      AppLanguage.spanish => 'Teoría y práctica',
    },
    StepKind.review => switch (language) {
      AppLanguage.portuguese => 'Revisão',
      AppLanguage.english => 'Review',
      AppLanguage.spanish => 'Repaso',
    },
    StepKind.assessment => switch (language) {
      AppLanguage.portuguese => 'Avaliação',
      AppLanguage.english => 'Assessment',
      AppLanguage.spanish => 'Evaluación',
    },
    StepKind.mock => switch (language) {
      AppLanguage.portuguese => 'Simulado',
      AppLanguage.english => 'Mock exam',
      AppLanguage.spanish => 'Simulacro',
    },
    StepKind.flashcards => switch (language) {
      AppLanguage.portuguese => 'Flashcards',
      AppLanguage.english => 'Flashcards',
      AppLanguage.spanish => 'Tarjetas',
    },
    StepKind.errorReview => switch (language) {
      AppLanguage.portuguese => 'Revisão de erros',
      AppLanguage.english => 'Error review',
      AppLanguage.spanish => 'Repaso de errores',
    },
  };

  String get openFlashcards => switch (language) {
    AppLanguage.portuguese => 'Estudar flashcards',
    AppLanguage.english => 'Study flashcards',
    AppLanguage.spanish => 'Estudiar tarjetas',
  };
  String get openErrorReview => switch (language) {
    AppLanguage.portuguese => 'Revisar erros',
    AppLanguage.english => 'Review mistakes',
    AppLanguage.spanish => 'Repasar errores',
  };
  String studyStatus(Map<String, dynamic> st) {
    int n(String k) => (st[k] as num?)?.toInt() ?? 0;
    final flash = st['kind'] == 'flashcards';
    switch (st['state']) {
      case 'unavailable':
        return flash
            ? switch (language) {
                AppLanguage.portuguese =>
                  'Ainda não há cartões publicados nesta etapa.',
                AppLanguage.english =>
                  'There are no published cards in this step yet.',
                AppLanguage.spanish =>
                  'Aún no hay tarjetas publicadas en esta etapa.',
              }
            : switch (language) {
                AppLanguage.portuguese =>
                  'Responda questões destes tópicos para ter o que revisar.',
                AppLanguage.english =>
                  'Answer questions on these topics to have something to review.',
                AppLanguage.spanish =>
                  'Responde preguntas de estos temas para tener qué repasar.',
              };
      case 'met':
        return switch (language) {
          AppLanguage.portuguese => 'Critério cumprido: pode concluir a etapa.',
          AppLanguage.english => 'Requirement met: you can complete the step.',
          AppLanguage.spanish =>
            'Requisito cumplido: puedes completar la etapa.',
        };
      default:
        return flash
            ? switch (language) {
                AppLanguage.portuguese =>
                  'Estudados ${n('studied')} de ${n('required')} cartões · tópicos cobertos ${n('nodes_covered')} de ${n('nodes')}',
                AppLanguage.english =>
                  'Studied ${n('studied')} of ${n('required')} cards · topics covered ${n('nodes_covered')} of ${n('nodes')}',
                AppLanguage.spanish =>
                  'Estudiadas ${n('studied')} de ${n('required')} tarjetas · temas cubiertos ${n('nodes_covered')} de ${n('nodes')}',
              }
            : switch (language) {
                AppLanguage.portuguese =>
                  'Erros pendentes nestes tópicos: ${n('pending')}',
                AppLanguage.english =>
                  'Pending mistakes on these topics: ${n('pending')}',
                AppLanguage.spanish =>
                  'Errores pendientes en estos temas: ${n('pending')}',
              };
    }
  }

  String get stepCriteria => switch (language) {
    AppLanguage.portuguese => 'Ainda não cumpriu o critério desta etapa.',
    AppLanguage.english => 'The requirement of this step is not met yet.',
    AppLanguage.spanish => 'Aún no cumples el requisito de esta etapa.',
  };

  String get markStepDone => switch (language) {
    AppLanguage.portuguese => 'Marcar etapa como concluída',
    AppLanguage.english => 'Mark step as done',
    AppLanguage.spanish => 'Marcar etapa como completada',
  };

  String stateLabel(StepState state) => switch (state) {
    StepState.notStarted => switch (language) {
      AppLanguage.portuguese => 'Não iniciada',
      AppLanguage.english => 'Not started',
      AppLanguage.spanish => 'No iniciada',
    },
    StepState.inProgress => switch (language) {
      AppLanguage.portuguese => 'Em andamento',
      AppLanguage.english => 'In progress',
      AppLanguage.spanish => 'En curso',
    },
    StepState.completed => switch (language) {
      AppLanguage.portuguese => 'Concluída',
      AppLanguage.english => 'Completed',
      AppLanguage.spanish => 'Completada',
    },
    StepState.locked => switch (language) {
      AppLanguage.portuguese => 'Bloqueada',
      AppLanguage.english => 'Locked',
      AppLanguage.spanish => 'Bloqueada',
    },
  };

  // ---- detalhe da etapa ----

  String get lockedNotice => switch (language) {
    AppLanguage.portuguese =>
      'Conclua as etapas anteriores para liberar esta etapa.',
    AppLanguage.english => 'Complete the previous steps to unlock this step.',
    AppLanguage.spanish => 'Completa las etapas anteriores para desbloquearla.',
  };

  String get theorySection => switch (language) {
    AppLanguage.portuguese => 'Teoria',
    AppLanguage.english => 'Theory',
    AppLanguage.spanish => 'Teoría',
  };

  String get practiceSection => switch (language) {
    AppLanguage.portuguese => 'Prática',
    AppLanguage.english => 'Practice',
    AppLanguage.spanish => 'Práctica',
  };

  String readSheet(int index, int total) => switch (language) {
    AppLanguage.portuguese =>
      total == 1 ? 'Ler a ficha' : 'Ler a ficha ${index + 1} de $total',
    AppLanguage.english =>
      total == 1 ? 'Read the sheet' : 'Read sheet ${index + 1} of $total',
    AppLanguage.spanish =>
      total == 1 ? 'Leer la ficha' : 'Leer la ficha ${index + 1} de $total',
  };

  String get markTheoryDone => switch (language) {
    AppLanguage.portuguese => 'Marcar teoria como estudada',
    AppLanguage.english => 'Mark theory as studied',
    AppLanguage.spanish => 'Marcar teoría como estudiada',
  };

  String get theoryDone => switch (language) {
    AppLanguage.portuguese => 'Teoria estudada',
    AppLanguage.english => 'Theory studied',
    AppLanguage.spanish => 'Teoría estudiada',
  };

  String get noSheets => switch (language) {
    AppLanguage.portuguese => 'Esta etapa não tem fichas de teoria.',
    AppLanguage.english => 'This step has no theory sheets.',
    AppLanguage.spanish => 'Esta etapa no tiene fichas de teoría.',
  };

  String answered(int done, int target) => switch (language) {
    AppLanguage.portuguese => 'Respondidas: $done de $target',
    AppLanguage.english => 'Answered: $done of $target',
    AppLanguage.spanish => 'Respondidas: $done de $target',
  };

  String get practice => switch (language) {
    AppLanguage.portuguese => 'Praticar',
    AppLanguage.english => 'Practice',
    AppLanguage.spanish => 'Practicar',
  };

  String get practiceAgain => switch (language) {
    AppLanguage.portuguese => 'Repetir a prática',
    AppLanguage.english => 'Practice again',
    AppLanguage.spanish => 'Repetir la práctica',
  };

  String get practiceDone => switch (language) {
    AppLanguage.portuguese => 'Meta de prática cumprida',
    AppLanguage.english => 'Practice goal reached',
    AppLanguage.spanish => 'Meta de práctica cumplida',
  };

  String scoreLine(
    int correct,
    int answered,
    int pct,
    int min,
  ) => switch (language) {
    AppLanguage.portuguese =>
      'Acertos: $correct de $answered ($pct%). Mínimo para concluir: $min%.',
    AppLanguage.english =>
      'Correct: $correct of $answered ($pct%). Minimum to complete: $min%.',
    AppLanguage.spanish =>
      'Aciertos: $correct de $answered ($pct%). Mínimo para completar: $min%.',
  };

  String get passScoreHint => switch (language) {
    AppLanguage.portuguese =>
      'Refaça as questões que errou para chegar ao mínimo e concluir a etapa.',
    AppLanguage.english =>
      'Redo the questions you missed to reach the minimum and complete the step.',
    AppLanguage.spanish =>
      'Rehaz las preguntas que fallaste para llegar al mínimo y completar la etapa.',
  };

  String get noQuestions => switch (language) {
    AppLanguage.portuguese =>
      'Ainda não há questões disponíveis para esta etapa. '
          'Ela não impede o avanço da trilha.',
    AppLanguage.english =>
      'There are no questions available for this step yet. '
          'It does not block your progress in the trail.',
    AppLanguage.spanish =>
      'Todavía no hay preguntas disponibles para esta etapa. '
          'No bloquea tu avance en la ruta.',
  };

  String fewQuestions(int available, int target) => switch (language) {
    AppLanguage.portuguese =>
      'Só há $available questões disponíveis (meta: $target). '
          'A meta se ajusta ao que existe.',
    AppLanguage.english =>
      'Only $available questions are available (goal: $target). '
          'The goal adjusts to what exists.',
    AppLanguage.spanish =>
      'Solo hay $available preguntas disponibles (meta: $target). '
          'La meta se ajusta a lo que existe.',
  };

  String get actionFailed => switch (language) {
    AppLanguage.portuguese => 'Não foi possível salvar. Tente novamente.',
    AppLanguage.english => 'Could not save. Try again.',
    AppLanguage.spanish => 'No se pudo guardar. Inténtalo de nuevo.',
  };

  /// Texto da recusa do servidor (PT409/PT422), com os números de `details`.
  String ruleError(LearningRuleFailure f) => switch (f.code) {
    'step_locked' => stepLocked(f.intList('missing_positions')),
    'theory_not_read' => theoryNotRead(
      f.intField('read'),
      f.intField('required'),
    ),
    'practice_not_reached' => practiceMissing(
      (f.intField('required') ?? 0) - (f.intField('answered') ?? 0),
    ),
    'pass_score_not_reached' => passScoreHint,
    'study_step_criteria_not_met' => stepCriteria,
    'step_unavailable' ||
    'track_unavailable' ||
    'sheet_unavailable' => contentUnavailable,
    _ => actionFailed,
  };

  String stepLocked(List<int> positions) {
    final list = positions.join(', ');
    return switch (language) {
      AppLanguage.portuguese =>
        positions.isEmpty
            ? 'Conclua a etapa anterior antes desta.'
            : positions.length == 1
            ? 'Conclua antes a etapa $list.'
            : 'Conclua antes as etapas $list.',
      AppLanguage.english =>
        positions.isEmpty
            ? 'Complete the previous step first.'
            : positions.length == 1
            ? 'Complete step $list first.'
            : 'Complete steps $list first.',
      AppLanguage.spanish =>
        positions.isEmpty
            ? 'Completa la etapa anterior antes de esta.'
            : positions.length == 1
            ? 'Completa antes la etapa $list.'
            : 'Completa antes las etapas $list.',
    };
  }

  String theoryNotRead(int? read, int? required) {
    final count = read != null && required != null;
    return switch (language) {
      AppLanguage.portuguese =>
        'Leia a teoria antes de marcar como estudada'
            '${count ? ' (lidas: $read de $required)' : ''}.',
      AppLanguage.english =>
        'Read the theory before marking it as studied'
            '${count ? ' (read: $read of $required)' : ''}.',
      AppLanguage.spanish =>
        'Lee la teoría antes de marcarla como estudiada'
            '${count ? ' (leídas: $read de $required)' : ''}.',
    };
  }

  String practiceMissing(int n) => switch (language) {
    AppLanguage.portuguese =>
      n <= 0
          ? 'Responda mais questões para cumprir a meta.'
          : n == 1
          ? 'Falta 1 questão para cumprir a meta.'
          : 'Faltam $n questões para cumprir a meta.',
    AppLanguage.english =>
      n <= 0
          ? 'Answer more questions to reach the goal.'
          : n == 1
          ? '1 more question to reach the goal.'
          : '$n more questions to reach the goal.',
    AppLanguage.spanish =>
      n <= 0
          ? 'Responde más preguntas para cumplir la meta.'
          : n == 1
          ? 'Falta 1 pregunta para cumplir la meta.'
          : 'Faltan $n preguntas para cumplir la meta.',
  };

  String get contentUnavailable => switch (language) {
    AppLanguage.portuguese =>
      'Este conteúdo não está mais disponível. Atualize a trilha.',
    AppLanguage.english =>
      'This content is no longer available. Refresh the trail.',
    AppLanguage.spanish =>
      'Este contenido ya no está disponible. Actualiza la ruta.',
  };

  // ---- home ----

  String get homeTitle => switch (language) {
    AppLanguage.portuguese => 'Continue estudando',
    AppLanguage.english => 'Keep studying',
    AppLanguage.spanish => 'Sigue estudiando',
  };

  String get homeReadingTitle => switch (language) {
    AppLanguage.portuguese => 'Continue lendo',
    AppLanguage.english => 'Keep reading',
    AppLanguage.spanish => 'Sigue leyendo',
  };

  String readPercent(int pct) => switch (language) {
    AppLanguage.portuguese => '$pct% lido',
    AppLanguage.english => '$pct% read',
    AppLanguage.spanish => '$pct% leído',
  };

  String get homeSeeAll => switch (language) {
    AppLanguage.portuguese => 'Ver trilhas',
    AppLanguage.english => 'See trails',
    AppLanguage.spanish => 'Ver rutas',
  };

  String get homeOpenSheet => switch (language) {
    AppLanguage.portuguese => 'Retomar leitura',
    AppLanguage.english => 'Resume reading',
    AppLanguage.spanish => 'Retomar lectura',
  };
}
