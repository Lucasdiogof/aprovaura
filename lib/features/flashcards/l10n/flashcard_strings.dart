import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:aura/features/flashcards/domain/flashcard_summary.dart';

class FlashcardStrings {
  const FlashcardStrings(this.language);
  final AppLanguage language;

  String _t(String pt, String en, String es) => switch (language) {
    AppLanguage.portuguese => pt,
    AppLanguage.english => en,
    AppLanguage.spanish => es,
  };
  String get settings =>
      _t('Preferências de estudo', 'Study settings', 'Preferencias de estudio');
  String get perSession =>
      _t('Cartões por sessão', 'Cards per session', 'Tarjetas por sesión');
  String get newPerDay =>
      _t('Novos por dia', 'New cards per day', 'Nuevas por día');
  String get nothingNow => _t(
    'Nada para estudar agora nesta etapa. Volte quando houver revisões.',
    'Nothing to study right now in this step. Come back when reviews are due.',
    'Nada que estudiar ahora en esta etapa. Vuelve cuando haya repasos.',
  );
  String get save => _t('Salvar', 'Save', 'Guardar');
  String get hub => _t('Flashcards', 'Flashcards', 'Tarjetas');
  String get due =>
      _t('Revisões pendentes', 'Due reviews', 'Repasos pendientes');
  String get overdue => _t('Atrasadas', 'Overdue', 'Atrasadas');
  String get newCards => _t('Cartões novos', 'New cards', 'Tarjetas nuevas');
  String get studied => _t('Estudados', 'Studied', 'Estudiadas');
  String get learned => _t('Aprendidos', 'Learned', 'Aprendidas');
  String get learnedExplanation => _t(
    'Aprendidos são cartões que chegaram à fase de revisão; isso não mede retenção real.',
    'Learned cards have reached the review phase; this is not a measured retention rate.',
    'Las tarjetas aprendidas llegaron a la fase de repaso; esto no mide la retención real.',
  );
  String get today => _t('Revisões hoje', 'Reviews today', 'Repasos hoy');
  String get resume =>
      _t('Continuar sessão', 'Continue session', 'Continuar sesión');
  String get startReview => _t('Revisar agora', 'Review now', 'Repasar ahora');
  String get startNew =>
      _t('Estudar novos', 'Study new cards', 'Estudiar nuevas');
  String get bySubject => _t('Por matéria', 'By subject', 'Por materia');
  String get byTopic => _t('Por tópico', 'By topic', 'Por tema');
  String get history => _t(
    'Histórico de avaliações',
    'Rating history',
    'Historial de valoraciones',
  );
  String get performance => _t(
    'Desempenho de memorização',
    'Memory progress',
    'Progreso de memorización',
  );
  String get noHistory => _t(
    'Nenhuma revisão registrada.',
    'No reviews recorded.',
    'No hay repasos registrados.',
  );
  String get more => _t('Carregar mais', 'Load more', 'Cargar más');
  String get sync => _t('Sincronizar', 'Sync', 'Sincronizar');
  String get pendingSync => _t(
    'Aguardando sincronização',
    'Waiting to sync',
    'Pendientes de sincronización',
  );
  String get rejectedSync => _t(
    'Revisões que o servidor não aceitou',
    'Reviews rejected by the server',
    'Repasos rechazados por el servidor',
  );
  String get rejectedHelp => _t(
    'As revisões recusadas não contam nas estatísticas. Confira o motivo; o registro local foi preservado.',
    'Rejected reviews do not count in statistics. Check the reason; the local record was preserved.',
    'Los repasos rechazados no cuentan en las estadísticas. Consulta el motivo; el registro local se conservó.',
  );
  String reason(String code) => switch (code) {
    'flashcard_unavailable' => _t(
      'Cartão indisponível',
      'Card unavailable',
      'Tarjeta no disponible',
    ),
    'flashcard_version_changed' => _t(
      'Versão do cartão alterada',
      'Card version changed',
      'Versión de tarjeta modificada',
    ),
    'invalid_review_time' => _t(
      'Horário inválido; confira o relógio',
      'Invalid time; check your clock',
      'Hora inválida; comprueba el reloj',
    ),
    _ => _t(
      'Evento inválido ou conflitante',
      'Invalid or conflicting event',
      'Evento inválido o en conflicto',
    ),
  };
  String get onlineRequired => _t(
    'Conecte-se para atualizar o catálogo e as estatísticas.',
    'Connect to refresh the catalog and statistics.',
    'Conéctate para actualizar el catálogo y las estadísticas.',
  );
  String get seePlans =>
      _t('Ver assinatura', 'See subscription', 'Ver suscripción');
  String get noContent => _t(
    'Ainda não há flashcards publicados.',
    'No flashcards published yet.',
    'Aún no hay tarjetas publicadas.',
  );
  String get newSession => _t('Nova sessão', 'New session', 'Nueva sesión');
  String get replaceSession => _t(
    'Iniciar outra sessão encerra a anterior neste aparelho. As revisões registradas serão preservadas.',
    'Starting a new session replaces the previous session on this device. Recorded reviews are kept.',
    'Iniciar otra sesión sustituye la anterior en este dispositivo. Los repasos registrados se conservan.',
  );
  String get close => _t('Voltar', 'Back', 'Volver');
  String get cancel => _t('Cancelar', 'Cancel', 'Cancelar');
  String get title => _t('Memorizar', 'Memorize', 'Memorizar');
  String get front => _t('Frente', 'Front', 'Anverso');
  String get back => _t('Resposta', 'Answer', 'Respuesta');
  String get reveal =>
      _t('Revelar resposta', 'Reveal answer', 'Mostrar respuesta');
  String get hint => _t('Dica', 'Hint', 'Pista');
  String get rating => _t(
    'Como foi lembrar?',
    'How well did you remember?',
    '¿Cómo te fue al recordar?',
  );
  String get retry => _t('Tentar novamente', 'Try again', 'Intentar de nuevo');
  String get loading =>
      _t('Carregando cartões', 'Loading cards', 'Cargando tarjetas');
  String get empty => _t(
    'Nenhum cartão disponível agora.',
    'No cards available now.',
    'No hay tarjetas disponibles ahora.',
  );
  String get done =>
      _t('Sessão concluída!', 'Session complete!', '¡Sesión completada!');
  String get fallback => _t(
    'Disponível em português',
    'Available in Portuguese',
    'Disponible en portugués',
  );
  String count(int n) =>
      _t('$n cartões revisados', '$n cards reviewed', '$n tarjetas repasadas');
  String grade(FlashcardGrade g) => switch (g) {
    FlashcardGrade.again => _t('Errei', 'Again', 'Otra vez'),
    FlashcardGrade.hard => _t('Difícil', 'Hard', 'Difícil'),
    FlashcardGrade.good => _t('Bom', 'Good', 'Bien'),
    FlashcardGrade.easy => _t('Fácil', 'Easy', 'Fácil'),
  };
  String interval(Duration d) =>
      d.inDays >= 1 ? '${d.inDays} d' : '${d.inMinutes} min';

  // ── Hub / navegação ────────────────────────────────────────────────────
  String get whatToMemorize => _t(
    'O que vamos memorizar?',
    'What shall we memorize?',
    '¿Qué vamos a memorizar?',
  );
  String get chooseContent => _t(
    'Escolha o conteúdo que deseja estudar e aprenda no seu ritmo.',
    'Pick what you want to study and learn at your own pace.',
    'Elige el contenido que quieres estudiar y aprende a tu ritmo.',
  );
  String get myPerformance =>
      _t('Meu desempenho', 'My progress', 'Mi desempeño');
  String get trackEvolution => _t(
    'Acompanhe sua evolução',
    'Follow your evolution',
    'Sigue tu evolución',
  );
  String categoryBlurb(String code) => switch (code) {
    'enem' => _t(
      'Prepare-se para o ENEM',
      'Get ready for the ENEM',
      'Prepárate para el ENEM',
    ),
    'vestibular' => _t(
      'Estude para ingressar na universidade',
      'Study to get into university',
      'Estudia para ingresar a la universidad',
    ),
    _ => _t(
      'Prepare-se para concursos públicos',
      'Get ready for civil service exams',
      'Prepárate para concursos públicos',
    ),
  };
  String get subjectsHeading => _t('Matérias', 'Subjects', 'Materias');
  String get searchSubject =>
      _t('Buscar matéria', 'Search subject', 'Buscar materia');
  String get noSubjectFound => _t(
    'Nenhuma matéria encontrada.',
    'No subjects found.',
    'No se encontraron materias.',
  );
  String cardsAndStudied(int total, int studied) => _t(
    '$total flashcards · $studied estudados',
    '$total flashcards · $studied studied',
    '$total tarjetas · $studied estudiadas',
  );
  String studiedOf(int studied, int total) => _t(
    '$studied de $total estudados',
    '$studied of $total studied',
    '$studied de $total estudiadas',
  );
  String cardsStudiedOf(int studied, int total) => _t(
    '$studied de $total cartões estudados',
    '$studied of $total cards studied',
    '$studied de $total tarjetas estudiadas',
  );
  String get letsMemorize =>
      _t('Vamos memorizar?', "Let's memorize?", '¿Memorizamos?');
  String get subjectBlurb => _t(
    'Estude os principais conteúdos desta matéria.',
    'Study the main contents of this subject.',
    'Estudia los contenidos principales de esta materia.',
  );
  String get studySubject =>
      _t('Estudar matéria', 'Study subject', 'Estudiar materia');
  String get studyByTopic =>
      _t('Estudar por tópico', 'Study by topic', 'Estudiar por tema');

  // ── Preparação da sessão ───────────────────────────────────────────────
  String get recommended =>
      _t('Estudo recomendado', 'Recommended study', 'Estudio recomendado');
  String recommendedDesc(int due, int fresh) => _t(
    '$due revisões e $fresh novos',
    '$due reviews and $fresh new',
    '$due repasos y $fresh nuevas',
  );
  String get learnNew => _t(
    'Aprender novos conteúdos',
    'Learn new content',
    'Aprender contenido nuevo',
  );
  String get reviewMode =>
      _t('Revisar conteúdos', 'Review content', 'Repasar contenido');
  String cardsReady(int n) => _t(
    '$n cartões disponíveis',
    '$n cards available',
    '$n tarjetas disponibles',
  );
  String get quantity =>
      _t('Quantidade de cartões', 'Number of cards', 'Cantidad de tarjetas');
  String get start => _t('Começar', 'Start', 'Empezar');
  String cardsN(int n) => _t('$n cartões', '$n cards', '$n tarjetas');
  String get raiseLimit => _t(
    'Liberar mais 10 novos hoje',
    'Allow 10 more new cards today',
    'Permitir 10 nuevas más hoy',
  );

  // ── Estados vazios e de erro ───────────────────────────────────────────
  String emptyTitle(FlashcardEmptyReason r) => switch (r) {
    FlashcardEmptyReason.noCards => _t(
      'Ainda não há flashcards aqui',
      'No flashcards here yet',
      'Aún no hay tarjetas aquí',
    ),
    FlashcardEmptyReason.allNewStudied => _t(
      'Tudo em dia por aqui',
      'All caught up here',
      'Todo al día por aquí',
    ),
    FlashcardEmptyReason.dailyLimit => _t(
      'Meta diária de novos cartões atingida',
      "Today's new-card limit reached",
      'Límite diario de tarjetas nuevas alcanzado',
    ),
    FlashcardEmptyReason.noReviews => _t(
      'Nenhuma revisão por agora',
      'No reviews right now',
      'Ningún repaso por ahora',
    ),
    FlashcardEmptyReason.unknown => _t(
      'Nenhum cartão disponível agora',
      'No cards available right now',
      'No hay tarjetas disponibles ahora',
    ),
  };
  String emptyBody(FlashcardEmptyReason r, {int fresh = 0}) => switch (r) {
    FlashcardEmptyReason.noCards => _t(
      'Este conteúdo ainda não tem flashcards publicados. Escolha outro tópico ou matéria.',
      'This content has no published flashcards yet. Pick another topic or subject.',
      'Este contenido aún no tiene tarjetas publicadas. Elige otro tema o materia.',
    ),
    FlashcardEmptyReason.allNewStudied => _t(
      'Você já estudou todos os cartões novos e não há revisões vencidas. Elas aparecem aqui quando chegar a hora, no ritmo da repetição espaçada.',
      'You have studied every new card and no reviews are due. They show up here when the time comes, following spaced repetition.',
      'Ya estudiaste todas las tarjetas nuevas y no hay repasos vencidos. Aparecerán aquí cuando llegue el momento.',
    ),
    FlashcardEmptyReason.dailyLimit => _t(
      'Você já estudou os novos cartões que definiu para hoje. Os outros $fresh cartões novos continuam esperando: voltam amanhã, ou libere mais hoje.',
      'You already studied the new cards you set for today. The other $fresh new cards are waiting: they return tomorrow, or allow more today.',
      'Ya estudiaste las tarjetas nuevas que definiste para hoy. Las otras $fresh nuevas siguen esperando: vuelven mañana, o permite más hoy.',
    ),
    FlashcardEmptyReason.noReviews => _t(
      'Sua memória está em dia. Quando houver revisões, elas aparecem aqui.',
      'Your memory is up to date. When reviews are due they will show up here.',
      'Tu memoria está al día. Cuando haya repasos aparecerán aquí.',
    ),
    FlashcardEmptyReason.unknown => _t(
      'Tente novamente em instantes.',
      'Try again in a moment.',
      'Inténtalo de nuevo en un momento.',
    ),
  };
  String get commErrorTitle => _t(
    'Não foi possível carregar',
    "Couldn't load this",
    'No se pudo cargar',
  );
  String get commErrorBody => _t(
    'Verifique sua conexão e tente novamente. Seu progresso está salvo.',
    'Check your connection and try again. Your progress is saved.',
    'Revisa tu conexión e inténtalo de nuevo. Tu progreso está guardado.',
  );
  String get restrictedTitle => _t(
    'Conteúdo indisponível no seu acesso',
    'Content not available on your access',
    'Contenido no disponible con tu acceso',
  );
  String get restrictedBody => _t(
    'Os flashcards fazem parte de um plano com acesso ativo.',
    'Flashcards are part of a plan with active access.',
    'Las tarjetas forman parte de un plan con acceso activo.',
  );
  String get backToSubject =>
      _t('Voltar para a matéria', 'Back to the subject', 'Volver a la materia');
  String get nothingPublished => _t(
    'Ainda não há flashcards publicados para você.',
    'No flashcards are published for you yet.',
    'Aún no hay tarjetas publicadas para ti.',
  );

  // ── Sessão ─────────────────────────────────────────────────────────────
  String get question => _t('Pergunta', 'Question', 'Pregunta');
  String get answerLabel => _t('Resposta', 'Answer', 'Respuesta');
  String get tryRecall => _t(
    'Tente lembrar da resposta antes de revelar.',
    'Try to recall the answer before revealing it.',
    'Intenta recordar la respuesta antes de mostrarla.',
  );
  String get leaveTitle =>
      _t('Sair da sessão?', 'Leave the session?', '¿Salir de la sesión?');
  String get leaveBody => _t(
    'Seu progresso fica salvo e você pode continuar depois.',
    'Your progress is saved and you can continue later.',
    'Tu progreso queda guardado y puedes continuar después.',
  );
  String get leave => _t('Sair', 'Leave', 'Salir');
  String get keepGoing => _t('Continuar', 'Keep going', 'Seguir');

  // ── Conclusão ──────────────────────────────────────────────────────────
  String get wellDone => _t('Muito bem!', 'Well done!', '¡Muy bien!');
  String get wellDoneBody => _t(
    'Mais um passo na sua preparação. Continue fortalecendo sua memória!',
    'One more step in your preparation. Keep strengthening your memory!',
    '¡Un paso más en tu preparación. Sigue fortaleciendo tu memoria!',
  );
  String get cardsStudiedLabel =>
      _t('Cartões estudados', 'Cards studied', 'Tarjetas estudiadas');
  String get newLabel => _t('Novos', 'New', 'Nuevas');
  String get reviewedLabel => _t('Revisados', 'Reviewed', 'Repasadas');
  String get learnedNow =>
      _t('Aprendidos agora', 'Learned now', 'Aprendidas ahora');
  String get howYouDid => _t('Como você se saiu', 'How you did', 'Cómo te fue');
  String get timeLabel => _t('Tempo', 'Time', 'Tiempo');
  String get continueStudying =>
      _t('Continuar estudando', 'Keep studying', 'Seguir estudiando');
  String duration(Duration d) {
    final m = d.inMinutes, s = d.inSeconds % 60;
    return m == 0 ? '${s}s' : '$m min ${s.toString().padLeft(2, '0')}s';
  }

  // ── Desempenho ─────────────────────────────────────────────────────────
  String get progressBySubject => _t(
    'Progresso por matéria',
    'Progress by subject',
    'Progreso por materia',
  );
  String get reviewsDone =>
      _t('Revisões feitas', 'Reviews done', 'Repasos hechos');
  String get ratingsToday =>
      _t('Avaliações de hoje', "Today's ratings", 'Valoraciones de hoy');
  String get last7Days => _t('Últimos 7 dias', 'Last 7 days', 'Últimos 7 días');
  String get pendingHeading => _t('Para revisar', 'To review', 'Para repasar');
  String get overviewHeading => _t('Visão geral', 'Overview', 'Resumen');
  String get nothingYet => _t(
    'Estude alguns cartões para ver seu desempenho aqui.',
    'Study a few cards to see your progress here.',
    'Estudia algunas tarjetas para ver tu desempeño aquí.',
  );
}
