import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/aurudo_reaction/domain/entities/essay_reaction_tier.dart';

class EssayStrings {
  const EssayStrings(this.language);

  final AppLanguage language;

  String get subjectLabel => switch (language) {
    AppLanguage.portuguese => 'Redação',
    AppLanguage.english => 'Essay',
    AppLanguage.spanish => 'Redacción',
  };

  String get themesSubtitle => switch (language) {
    AppLanguage.portuguese => 'Escolha um tema e pratique sua escrita.',
    AppLanguage.english => 'Pick a theme and practise your writing.',
    AppLanguage.spanish => 'Elige un tema y practica tu escritura.',
  };

  String get draftBadge => switch (language) {
    AppLanguage.portuguese => 'Rascunho',
    AppLanguage.english => 'Draft',
    AppLanguage.spanish => 'Borrador',
  };

  /// Shown while the server is still marking an attempt.
  String get evaluatingBadge => switch (language) {
    AppLanguage.portuguese => 'Corrigindo',
    AppLanguage.english => 'Marking',
    AppLanguage.spanish => 'Corrigiendo',
  };

  String get startButton => switch (language) {
    AppLanguage.portuguese => 'Começar redação',
    AppLanguage.english => 'Start writing',
    AppLanguage.spanish => 'Empezar redacción',
  };

  String get continueButton => switch (language) {
    AppLanguage.portuguese => 'Continuar redação',
    AppLanguage.english => 'Continue writing',
    AppLanguage.spanish => 'Continuar redacción',
  };

  String get newAttemptButton => switch (language) {
    AppLanguage.portuguese => 'Fazer nova redação',
    AppLanguage.english => 'Write a new one',
    AppLanguage.spanish => 'Escribir una nueva',
  };

  String get proposalHeading => switch (language) {
    AppLanguage.portuguese => 'Proposta de redação',
    AppLanguage.english => 'Writing prompt',
    AppLanguage.spanish => 'Propuesta de redacción',
  };

  String get supportingTextsHeading => switch (language) {
    AppLanguage.portuguese => 'Textos motivadores',
    AppLanguage.english => 'Motivating texts',
    AppLanguage.spanish => 'Textos motivadores',
  };

  String get lastScoreLabel => switch (language) {
    AppLanguage.portuguese => 'Última nota',
    AppLanguage.english => 'Last score',
    AppLanguage.spanish => 'Última nota',
  };

  String get emptyTitle => switch (language) {
    AppLanguage.portuguese => 'Nenhum tema disponível no momento.',
    AppLanguage.english => 'No themes available right now.',
    AppLanguage.spanish => 'No hay temas disponibles por ahora.',
  };

  String get errorMessage => switch (language) {
    AppLanguage.portuguese =>
      'Não conseguimos carregar os temas agora. Verifique sua conexão e '
          'tente de novo.',
    AppLanguage.english =>
      "We couldn't load the themes right now. Check your connection and "
          'try again.',
    AppLanguage.spanish =>
      'No pudimos cargar los temas ahora. Revisa tu conexión e intenta '
          'de nuevo.',
  };

  String get themeErrorMessage => switch (language) {
    AppLanguage.portuguese =>
      'Não conseguimos carregar este tema agora. Tente de novo.',
    AppLanguage.english => "We couldn't load this theme right now. Try again.",
    AppLanguage.spanish =>
      'No pudimos cargar este tema ahora. Intenta de nuevo.',
  };

  String get retryButton => switch (language) {
    AppLanguage.portuguese => 'Tentar novamente',
    AppLanguage.english => 'Try again',
    AppLanguage.spanish => 'Intentar de nuevo',
  };

  String get backButton => switch (language) {
    AppLanguage.portuguese => 'Voltar',
    AppLanguage.english => 'Back',
    AppLanguage.spanish => 'Volver',
  };

  String get editorHint => switch (language) {
    AppLanguage.portuguese => 'Comece a escrever sua redação...',
    AppLanguage.english => 'Start writing your essay...',
    AppLanguage.spanish => 'Empieza a escribir tu redacción...',
  };

  String wordCount(int count) => switch (language) {
    AppLanguage.portuguese => '$count ${count == 1 ? 'palavra' : 'palavras'}',
    AppLanguage.english => '$count ${count == 1 ? 'word' : 'words'}',
    AppLanguage.spanish => '$count ${count == 1 ? 'palabra' : 'palabras'}',
  };

  String minimumWordsHint(int minimum) => switch (language) {
    AppLanguage.portuguese => 'Mínimo de $minimum palavras para enviar.',
    AppLanguage.english => 'At least $minimum words to send.',
    AppLanguage.spanish => 'Mínimo de $minimum palabras para enviar.',
  };

  String submitTooShort(int minimum) => switch (language) {
    AppLanguage.portuguese =>
      'Escreva pelo menos $minimum palavras antes de enviar para correção. '
          'Seu texto continua salvo aqui.',
    AppLanguage.english =>
      'Write at least $minimum words before sending for marking. Your text '
          'is still saved here.',
    AppLanguage.spanish =>
      'Escribe al menos $minimum palabras antes de enviar para corrección. '
          'Tu texto sigue guardado aquí.',
  };

  String get savingStatus => switch (language) {
    AppLanguage.portuguese => 'Salvando...',
    AppLanguage.english => 'Saving...',
    AppLanguage.spanish => 'Guardando...',
  };

  String get savedStatus => switch (language) {
    AppLanguage.portuguese => 'Salvo',
    AppLanguage.english => 'Saved',
    AppLanguage.spanish => 'Guardado',
  };

  String get saveFailedStatus => switch (language) {
    AppLanguage.portuguese => 'Não foi possível salvar',
    AppLanguage.english => "Couldn't save",
    AppLanguage.spanish => 'No se pudo guardar',
  };

  String get retrySaveAction => switch (language) {
    AppLanguage.portuguese => 'Tentar de novo',
    AppLanguage.english => 'Try again',
    AppLanguage.spanish => 'Intentar de nuevo',
  };

  String get saveDraftAction => switch (language) {
    AppLanguage.portuguese => 'Salvar rascunho',
    AppLanguage.english => 'Save draft',
    AppLanguage.spanish => 'Guardar borrador',
  };

  String get draftSavedFeedback => switch (language) {
    AppLanguage.portuguese => 'Rascunho salvo.',
    AppLanguage.english => 'Draft saved.',
    AppLanguage.spanish => 'Borrador guardado.',
  };

  String get deleteDraftAction => switch (language) {
    AppLanguage.portuguese => 'Apagar rascunho',
    AppLanguage.english => 'Delete draft',
    AppLanguage.spanish => 'Borrar borrador',
  };

  String get deleteDraftTitle => switch (language) {
    AppLanguage.portuguese => 'Apagar rascunho?',
    AppLanguage.english => 'Delete draft?',
    AppLanguage.spanish => '¿Borrar borrador?',
  };

  String get deleteDraftDescription => switch (language) {
    AppLanguage.portuguese =>
      'Todo o texto desta redação será apagado. Esta ação não pode ser '
          'desfeita.',
    AppLanguage.english =>
      'All the text of this essay will be deleted. This cannot be undone.',
    AppLanguage.spanish =>
      'Todo el texto de esta redacción se borrará. Esta acción no se '
          'puede deshacer.',
  };

  String get deleteDraftFailed => switch (language) {
    AppLanguage.portuguese =>
      'Não conseguimos apagar seu rascunho. Seu texto continua aqui.',
    AppLanguage.english =>
      "We couldn't delete your draft. Your text is still here.",
    AppLanguage.spanish =>
      'No pudimos borrar tu borrador. Tu texto sigue aquí.',
  };

  String get cancelAction => switch (language) {
    AppLanguage.portuguese => 'Cancelar',
    AppLanguage.english => 'Cancel',
    AppLanguage.spanish => 'Cancelar',
  };

  String get unsavedTitle => switch (language) {
    AppLanguage.portuguese => 'Não foi possível salvar sua redação',
    AppLanguage.english => "We couldn't save your essay",
    AppLanguage.spanish => 'No pudimos guardar tu redacción',
  };

  String get unsavedDescription => switch (language) {
    AppLanguage.portuguese => 'Seu texto ainda não foi salvo.',
    AppLanguage.english => 'Your text has not been saved yet.',
    AppLanguage.spanish => 'Tu texto todavía no se ha guardado.',
  };

  String get trySavingAgain => switch (language) {
    AppLanguage.portuguese => 'Tentar salvar novamente',
    AppLanguage.english => 'Try saving again',
    AppLanguage.spanish => 'Intentar guardar de nuevo',
  };

  String get leaveAnyway => switch (language) {
    AppLanguage.portuguese => 'Sair mesmo assim',
    AppLanguage.english => 'Leave anyway',
    AppLanguage.spanish => 'Salir de todos modos',
  };

  String get viewPromptAction => switch (language) {
    AppLanguage.portuguese => 'Ver proposta',
    AppLanguage.english => 'View prompt',
    AppLanguage.spanish => 'Ver propuesta',
  };

  String get editorLoadFailed => switch (language) {
    AppLanguage.portuguese =>
      'Não conseguimos abrir sua redação agora. Tente de novo.',
    AppLanguage.english => "We couldn't open your essay now. Try again.",
    AppLanguage.spanish =>
      'No pudimos abrir tu redacción ahora. Intenta de nuevo.',
  };

  String get submitAction => switch (language) {
    AppLanguage.portuguese => 'Enviar para correção',
    AppLanguage.english => 'Send for marking',
    AppLanguage.spanish => 'Enviar para corrección',
  };

  String get submitConfirmTitle => switch (language) {
    AppLanguage.portuguese => 'Enviar redação para correção?',
    AppLanguage.english => 'Send this essay for marking?',
    AppLanguage.spanish => '¿Enviar la redacción a corrección?',
  };

  /// Shown right above the final "send" button: the text goes to an
  /// external AI provider (Groq/Cloudflare; see the privacy policy) -- the person
  /// should know that before deciding to send.
  String get aiCorrectionNotice => switch (language) {
    AppLanguage.portuguese =>
      'A correção é feita por inteligência artificial de provedores externos '
          '(Groq e Cloudflare). Só o texto e o tema são enviados, sem seus '
          'dados de conta, e a escolha do provedor é automática. Não escreva '
          'dados pessoais na redação.',
    AppLanguage.english =>
      'Your essay is graded by AI from external providers (Groq and '
          'Cloudflare). Only the text and the topic are sent, without your '
          "account details, and the provider is chosen automatically. Don't "
          'include personal data in your essay.',
    AppLanguage.spanish =>
      'La corrección la hace inteligencia artificial de proveedores externos '
          '(Groq y Cloudflare). Solo se envían el texto y el tema, sin tus '
          'datos de cuenta, y el proveedor se elige automáticamente. No '
          'escribas datos personales en la redacción.',
  };

  String get privacyPolicyLink => switch (language) {
    AppLanguage.portuguese => 'Política de Privacidade',
    AppLanguage.english => 'Privacy Policy',
    AppLanguage.spanish => 'Política de Privacidad',
  };

  String get submitConfirmDescription => switch (language) {
    AppLanguage.portuguese =>
      'Depois de enviada, esta versão da redação não poderá mais ser '
          'alterada. Você pode escrever uma nova tentativa depois.',
    AppLanguage.english =>
      'Once sent, this version cannot be changed. You can write another '
          'attempt later.',
    AppLanguage.spanish =>
      'Una vez enviada, esta versión de la redacción ya no se podrá '
          'cambiar. Puedes escribir otro intento después.',
  };

  String get submitConfirmAction => switch (language) {
    AppLanguage.portuguese => 'Enviar redação',
    AppLanguage.english => 'Send essay',
    AppLanguage.spanish => 'Enviar redacción',
  };

  String get submitReviewAction => switch (language) {
    AppLanguage.portuguese => 'Voltar e revisar',
    AppLanguage.english => 'Back to review',
    AppLanguage.spanish => 'Volver y revisar',
  };

  String get submitFailed => switch (language) {
    AppLanguage.portuguese =>
      'Não conseguimos enviar sua redação. Seu texto continua salvo aqui.',
    AppLanguage.english =>
      "We couldn't send your essay. Your text is still saved here.",
    AppLanguage.spanish =>
      'No pudimos enviar tu redacción. Tu texto sigue guardado aquí.',
  };

  String get submitSaveFailed => switch (language) {
    AppLanguage.portuguese =>
      'Não conseguimos salvar a última versão do seu texto, então não '
          'enviamos nada. Tente de novo.',
    AppLanguage.english =>
      "We couldn't save your latest text, so nothing was sent. Try again.",
    AppLanguage.spanish =>
      'No pudimos guardar la última versión de tu texto, así que no se '
          'envió nada. Intenta de nuevo.',
  };

  /// Status of an attempt nobody has started marking yet. Deliberately not
  /// "corrigindo": no evaluation has begun.
  String get statusSubmitted => switch (language) {
    AppLanguage.portuguese => 'Aguardando correção',
    AppLanguage.english => 'Waiting for marking',
    AppLanguage.spanish => 'Esperando corrección',
  };

  String get statusEvaluating => switch (language) {
    AppLanguage.portuguese => 'Corrigindo',
    AppLanguage.english => 'Marking',
    AppLanguage.spanish => 'Corrigiendo',
  };

  String get statusEvaluated => switch (language) {
    AppLanguage.portuguese => 'Corrigida',
    AppLanguage.english => 'Marked',
    AppLanguage.spanish => 'Corregida',
  };

  String get statusFailed => switch (language) {
    AppLanguage.portuguese => 'Não foi possível concluir a correção.',
    AppLanguage.english => "We couldn't finish the marking.",
    AppLanguage.spanish => 'No pudimos terminar la corrección.',
  };

  /// Short form of the failed status, for the theme card.
  String get statusFailedShort => switch (language) {
    AppLanguage.portuguese => 'Correção pendente',
    AppLanguage.english => 'Marking pending',
    AppLanguage.spanish => 'Corrección pendiente',
  };

  String get statusSubmittedShort => switch (language) {
    AppLanguage.portuguese => 'Enviada',
    AppLanguage.english => 'Sent',
    AppLanguage.spanish => 'Enviada',
  };

  String get attemptsHeading => switch (language) {
    AppLanguage.portuguese => 'Tentativas',
    AppLanguage.english => 'Attempts',
    AppLanguage.spanish => 'Intentos',
  };

  String scorePoints(int score) => switch (language) {
    AppLanguage.portuguese => '$score pontos',
    AppLanguage.english => '$score points',
    AppLanguage.spanish => '$score puntos',
  };

  String get submittedTextHeading => switch (language) {
    AppLanguage.portuguese => 'Texto enviado',
    AppLanguage.english => 'Text sent',
    AppLanguage.spanish => 'Texto enviado',
  };

  String get continueNewAttemptButton => switch (language) {
    AppLanguage.portuguese => 'Continuar nova redação',
    AppLanguage.english => 'Continue the new one',
    AppLanguage.spanish => 'Continuar la nueva redacción',
  };

  String get submissionLoadFailed => switch (language) {
    AppLanguage.portuguese =>
      'Não conseguimos abrir esta tentativa agora. Tente de novo.',
    AppLanguage.english => "We couldn't open this attempt now. Try again.",
    AppLanguage.spanish =>
      'No pudimos abrir este intento ahora. Intenta de nuevo.',
  };

  String get evaluatingHint => switch (language) {
    AppLanguage.portuguese =>
      'Estamos corrigindo sua redação. Pode sair do app: quando voltar, o '
          'resultado estará aqui.',
    AppLanguage.english =>
      "We're marking your essay. You can leave the app -- the result will "
          'be here when you come back.',
    AppLanguage.spanish =>
      'Estamos corrigiendo tu redacción. Puedes salir de la app: cuando '
          'vuelvas, el resultado estará aquí.',
  };

  String get stillEvaluatingHint => switch (language) {
    AppLanguage.portuguese =>
      'A correção está demorando mais que o normal. Volte daqui a pouco '
          'para ver o resultado.',
    AppLanguage.english =>
      'The marking is taking longer than usual. Come back in a bit to see '
          'the result.',
    AppLanguage.spanish =>
      'La corrección está tardando más de lo normal. Vuelve en un rato '
          'para ver el resultado.',
  };

  String get retryEvaluationAction => switch (language) {
    AppLanguage.portuguese => 'Tentar corrigir de novo',
    AppLanguage.english => 'Try marking again',
    AppLanguage.spanish => 'Intentar corregir de nuevo',
  };

  String get evaluationDailyLimit => switch (language) {
    AppLanguage.portuguese =>
      'Você atingiu o limite de correções de hoje. Tente novamente amanhã.',
    AppLanguage.english =>
      "You've reached today's marking limit. Try again tomorrow.",
    AppLanguage.spanish =>
      'Alcanzaste el límite de correcciones de hoy. Intenta de nuevo '
          'mañana.',
  };

  String get evaluationUnavailable => switch (language) {
    AppLanguage.portuguese =>
      'Não foi possível corrigir sua redação agora. Seu texto está salvo. '
          'Tente novamente em alguns instantes.',
    AppLanguage.english =>
      "We couldn't mark your essay right now. Your text is saved. Please "
          'try again in a few moments.',
    AppLanguage.spanish =>
      'No fue posible corregir tu redacción ahora. Tu texto está guardado. '
          'Inténtalo de nuevo en unos instantes.',
  };

  String get evaluationInvalidOutput => switch (language) {
    AppLanguage.portuguese =>
      'Não foi possível corrigir sua redação agora. Seu texto está salvo. '
          'Tente novamente em alguns instantes.',
    AppLanguage.english =>
      "We couldn't mark your essay right now. Your text is saved. Please "
          'try again in a few moments.',
    AppLanguage.spanish =>
      'No fue posible corregir tu redacción ahora. Tu texto está guardado. '
          'Inténtalo de nuevo en unos instantes.',
  };

  String get evaluationNotAllowed => switch (language) {
    AppLanguage.portuguese => 'A correção automática não está disponível para esta conta no momento. Sua redação foi salva e continua no seu histórico.',
    AppLanguage.english => 'Automatic marking is not available for this account right now. Your essay is saved in your history.',
    AppLanguage.spanish => 'La corrección automática no está disponible para esta cuenta por ahora. Tu redacción quedó guardada en tu historial.',
  };

  String get aiAgeUnknownBody => switch (language) {
    AppLanguage.portuguese => 'Para usar a correção por IA precisamos saber sua idade. Sua redação está salva e nenhuma correção foi consumida.',
    AppLanguage.english => 'To use AI marking we need to know your age. Your essay is saved and no marking was used.',
    AppLanguage.spanish => 'Para usar la corrección por IA necesitamos saber tu edad. Tu redacción está guardada y no se consumió ninguna corrección.',
  };

  String get aiAgeInformAction => switch (language) {
    AppLanguage.portuguese => 'Informar data de nascimento',
    AppLanguage.english => 'Enter date of birth',
    AppLanguage.spanish => 'Indicar fecha de nacimiento',
  };

  String get aiGuardianBody => switch (language) {
    AppLanguage.portuguese => 'A correção por IA para menores de 18 anos depende da autorização de um responsável. Sua redação está salva e nenhuma correção foi consumida.',
    AppLanguage.english => "AI marking for people under 18 depends on a guardian's authorization. Your essay is saved and no marking was used.",
    AppLanguage.spanish => 'La corrección por IA para menores de 18 años depende de la autorización de un responsable. Tu redacción está guardada y no se consumió ninguna corrección.',
  };

  String get aiGuardianAction => switch (language) {
    AppLanguage.portuguese => 'Pedir autorização ao responsável',
    AppLanguage.english => 'Ask guardian for authorization',
    AppLanguage.spanish => 'Pedir autorización al responsable',
  };

  String get aiGuardianPendingBody => switch (language) {
    AppLanguage.portuguese => 'Aguardando a autorização do responsável. Sua redação está salva e nenhuma correção foi consumida.',
    AppLanguage.english => "Waiting for your guardian's authorization. Your essay is saved and no marking was used.",
    AppLanguage.spanish => 'Esperando la autorización del responsable. Tu redacción está guardada y no se consumió ninguna corrección.',
  };

  String get reportAction => switch (language) {
    AppLanguage.portuguese => 'Denunciar esta correção',
    AppLanguage.english => 'Report this marking',
    AppLanguage.spanish => 'Denunciar esta corrección',
  };

  String get reportTitle => switch (language) {
    AppLanguage.portuguese => 'O que há de errado com esta correção?',
    AppLanguage.english => 'What is wrong with this marking?',
    AppLanguage.spanish => '¿Qué tiene de malo esta corrección?',
  };

  String get reportReasonIncorrect => switch (language) {
    AppLanguage.portuguese => 'Está incorreta',
    AppLanguage.english => 'It is incorrect',
    AppLanguage.spanish => 'Es incorrecta',
  };

  String get reportReasonOffensive => switch (language) {
    AppLanguage.portuguese => 'Está ofensiva',
    AppLanguage.english => 'It is offensive',
    AppLanguage.spanish => 'Es ofensiva',
  };

  String get reportReasonInappropriate => switch (language) {
    AppLanguage.portuguese => 'Está inadequada',
    AppLanguage.english => 'It is inappropriate',
    AppLanguage.spanish => 'Es inapropiada',
  };

  String get reportReasonOther => switch (language) {
    AppLanguage.portuguese => 'Outro motivo',
    AppLanguage.english => 'Another reason',
    AppLanguage.spanish => 'Otro motivo',
  };

  String get reportDetailsHint => switch (language) {
    AppLanguage.portuguese => 'Conte mais (opcional, até 500 caracteres)',
    AppLanguage.english => 'Tell us more (optional, up to 500 characters)',
    AppLanguage.spanish => 'Cuéntanos más (opcional, hasta 500 caracteres)',
  };

  String get reportSend => switch (language) {
    AppLanguage.portuguese => 'Enviar denúncia',
    AppLanguage.english => 'Send report',
    AppLanguage.spanish => 'Enviar denuncia',
  };

  String get reportSent => switch (language) {
    AppLanguage.portuguese => 'Denúncia recebida. Obrigado: vamos analisar.',
    AppLanguage.english => 'Report received. Thank you: we will review it.',
    AppLanguage.spanish => 'Denuncia recibida. Gracias: la vamos a revisar.',
  };

  String get reportFailed => switch (language) {
    AppLanguage.portuguese => 'Não foi possível enviar agora. Tente novamente.',
    AppLanguage.english => 'Could not send right now. Please try again.',
    AppLanguage.spanish => 'No se pudo enviar ahora. Inténtalo de nuevo.',
  };

  String get evaluationNotConfigured => switch (language) {
    AppLanguage.portuguese =>
      'A correção automática de redações não está habilitada no momento. '
          'Sua redação foi salva e continua no seu histórico.',
    AppLanguage.english =>
      'Automatic essay marking is not enabled at the moment. Your essay '
          'is saved in your history.',
    AppLanguage.spanish =>
      'La corrección automática de redacciones no está habilitada por '
          'ahora. Tu redacción está guardada en tu historial.',
  };

  /// Always next to the score. The marking is a study aid, not the ENEM.
  String get estimatedScoreLabel => switch (language) {
    AppLanguage.portuguese => 'Nota estimada',
    AppLanguage.english => 'Estimated score',
    AppLanguage.spanish => 'Nota estimada',
  };

  String get estimatedScoreNote => switch (language) {
    AppLanguage.portuguese =>
      'Estimativa de treino, feita por IA. Não é a nota oficial do ENEM, '
          'que exige redação em português.',
    AppLanguage.english =>
      'A practice estimate, produced by AI. Not an official ENEM score: the '
          'real exam requires an essay in Portuguese.',
    AppLanguage.spanish =>
      'Estimación de práctica, generada por IA. No es la nota oficial del '
          'ENEM, que exige la redacción en portugués.',
  };

  String outOf(int max) => switch (language) {
    AppLanguage.portuguese => 'de $max',
    AppLanguage.english => 'of $max',
    AppLanguage.spanish => 'de $max',
  };

  String get competenciesHeading => switch (language) {
    AppLanguage.portuguese => 'Competências',
    AppLanguage.english => 'Competencies',
    AppLanguage.spanish => 'Competencias',
  };

  String competencyLabel(String key) {
    final number = key.replaceAll(RegExp('[^0-9]'), '');
    return switch (language) {
      AppLanguage.portuguese => 'Competência $number',
      AppLanguage.english => 'Competency $number',
      AppLanguage.spanish => 'Competencia $number',
    };
  }

  /// The official name of an ENEM competency (c1..c5), in the app's
  /// language. The server stores a title with each evaluation, but in the
  /// language it was marked in; this one always follows the app. Null for
  /// a key outside c1..c5, so the caller can fall back to the stored one.
  String? competencyTitle(String key) => switch ((key, language)) {
    ('c1', AppLanguage.portuguese) =>
      'Domínio da norma padrão da língua escrita',
    ('c1', AppLanguage.english) => 'Command of the standard written language',
    ('c1', AppLanguage.spanish) =>
      'Dominio de la norma estándar de la lengua escrita',
    ('c2', AppLanguage.portuguese) =>
      'Compreender a proposta e aplicar conceitos das várias áreas',
    ('c2', AppLanguage.english) =>
      'Understanding the prompt and applying concepts from different fields',
    ('c2', AppLanguage.spanish) =>
      'Comprender la propuesta y aplicar conceptos de varias áreas',
    ('c3', AppLanguage.portuguese) =>
      'Selecionar, relacionar, organizar e interpretar informações',
    ('c3', AppLanguage.english) =>
      'Selecting, relating, organizing and interpreting information',
    ('c3', AppLanguage.spanish) =>
      'Seleccionar, relacionar, organizar e interpretar información',
    ('c4', AppLanguage.portuguese) =>
      'Conhecimento dos mecanismos linguísticos de argumentação',
    ('c4', AppLanguage.english) =>
      'Knowledge of the linguistic devices of argumentation',
    ('c4', AppLanguage.spanish) =>
      'Conocimiento de los mecanismos lingüísticos de argumentación',
    ('c5', AppLanguage.portuguese) =>
      'Proposta de intervenção que respeite os direitos humanos',
    ('c5', AppLanguage.english) =>
      'A proposal for intervention that respects human rights',
    ('c5', AppLanguage.spanish) =>
      'Propuesta de intervención que respete los derechos humanos',
    _ => null,
  };

  String get whatWentWellHeading => switch (language) {
    AppLanguage.portuguese => 'O que funcionou',
    AppLanguage.english => 'What worked',
    AppLanguage.spanish => 'Qué funcionó',
  };

  String get whatToImproveHeading => switch (language) {
    AppLanguage.portuguese => 'O que melhorar',
    AppLanguage.english => 'What to improve',
    AppLanguage.spanish => 'Qué mejorar',
  };

  String get evidenceHeading => switch (language) {
    AppLanguage.portuguese => 'No seu texto',
    AppLanguage.english => 'In your text',
    AppLanguage.spanish => 'En tu texto',
  };

  String get generalFeedbackHeading => switch (language) {
    AppLanguage.portuguese => 'Comentário geral',
    AppLanguage.english => 'Overall comment',
    AppLanguage.spanish => 'Comentario general',
  };

  String get strengthsHeading => switch (language) {
    AppLanguage.portuguese => 'Pontos fortes',
    AppLanguage.english => 'Strengths',
    AppLanguage.spanish => 'Puntos fuertes',
  };

  String get priorityHeading => switch (language) {
    AppLanguage.portuguese => 'Comece por aqui',
    AppLanguage.english => 'Start here',
    AppLanguage.spanish => 'Empieza por aquí',
  };

  String get themeDeviationWarning => switch (language) {
    AppLanguage.portuguese =>
      'A correção achou que o texto pode ter fugido do tema proposto. Vale '
          'reler a proposta antes da próxima tentativa.',
    AppLanguage.english =>
      'The marking suspects the text may have strayed from the proposal. '
          'Worth rereading it before the next attempt.',
    AppLanguage.spanish =>
      'La corrección detectó que el texto pudo haberse alejado del tema '
          'propuesto. Vale la pena releer la propuesta antes del próximo '
          'intento.',
  };

  String get insufficientTextWarning => switch (language) {
    AppLanguage.portuguese =>
      'O texto ficou curto demais para uma avaliação completa. Uma redação '
          'mais desenvolvida recebe uma correção mais útil.',
    AppLanguage.english =>
      'The text was too short for a full assessment. A longer essay gets a '
          'more useful marking.',
    AppLanguage.spanish =>
      'El texto quedó demasiado corto para una evaluación completa. Una '
          'redacción más desarrollada recibe una corrección más útil.',
  };

  String get writeAnotherAction => switch (language) {
    AppLanguage.portuguese => 'Fazer nova redação',
    AppLanguage.english => 'Write another one',
    AppLanguage.spanish => 'Escribir otra redacción',
  };

  String get themeLoadFailed => switch (language) {
    AppLanguage.portuguese =>
      'Não conseguimos abrir a proposta agora. Tente de novo.',
    AppLanguage.english => "We couldn't open the proposal now. Try again.",
    AppLanguage.spanish =>
      'No pudimos abrir la propuesta ahora. Intenta de nuevo.',
  };

  /// Read by screen readers while the essay is being sent (the overlay
  /// itself shows only the loader).
  String get sendingEssay => switch (language) {
    AppLanguage.portuguese => 'Enviando redação...',
    AppLanguage.english => 'Sending your essay...',
    AppLanguage.spanish => 'Enviando tu redacción...',
  };

  /// Aurudo, right after the essay was accepted. A hand-off, not a win.
  /// No promise of how long it takes.
  /// The line Aurudo opens a correction with, by score band. Never a
  /// verdict on the person: even the lowest band is about what comes next.
  String correctionHeadline(EssayReactionTier tier) => switch (tier) {
    EssayReactionTier.excellent => switch (language) {
      AppLanguage.portuguese => 'Excelente redação!',
      AppLanguage.english => 'Excellent essay!',
      AppLanguage.spanish => '¡Excelente redacción!',
    },
    EssayReactionTier.great => switch (language) {
      AppLanguage.portuguese => 'Mandou muito bem!',
      AppLanguage.english => 'You did really well!',
      AppLanguage.spanish => '¡Lo hiciste muy bien!',
    },
    EssayReactionTier.developing => switch (language) {
      AppLanguage.portuguese => 'Boa evolução',
      AppLanguage.english => 'Good progress',
      AppLanguage.spanish => 'Buena evolución',
    },
    EssayReactionTier.encourage => switch (language) {
      AppLanguage.portuguese => 'Vamos evoluir juntos',
      AppLanguage.english => "Let's improve this together",
      AppLanguage.spanish => 'Vamos a mejorar juntos',
    },
  };

  /// What a screen reader says for the score card, in one piece.
  String estimatedScoreSemantics(int score, int max) => switch (language) {
    AppLanguage.portuguese => 'Nota estimada: $score de $max',
    AppLanguage.english => 'Estimated score: $score out of $max',
    AppLanguage.spanish => 'Nota estimada: $score de $max',
  };
}
