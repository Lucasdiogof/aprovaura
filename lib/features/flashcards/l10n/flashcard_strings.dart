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
}
