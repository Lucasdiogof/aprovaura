/// O que o Aurudo faz, sem saber de arquivo, formato ou player.
enum AurudoMove {
  enter,
  greet,
  farewell,
  correct,
  comfort,
  celebrate,
  farm,
  rest,
}

/// Quando o Aurudo reage numa sessão de questões. Regra: ele não aparece em toda resposta.
///
/// - 1º acerto da sessão: [AurudoMove.correct]; depois, só se passou [cooldown] desde a última
///   reação pequena;
/// - a cada [streakToCelebrate] acertos seguidos: [AurudoMove.celebrate] (ignora o cooldown);
/// - [missesToComfort] erros seguidos: [AurudoMove.comfort] (ignora o cooldown);
/// - qualquer outro caso: nada (null).
class AurudoReactionPolicy {
  AurudoReactionPolicy({
    this.cooldown = const Duration(seconds: 20),
    this.streakToCelebrate = 3,
    this.missesToComfort = 2,
  });

  final Duration cooldown;
  final int streakToCelebrate;
  final int missesToComfort;

  int _streak = 0, _misses = 0, _answers = 0;
  DateTime? _lastSmall;

  int get streak => _streak;
  int get misses => _misses;

  AurudoMove? onAnswer({required bool correct, required DateTime now}) {
    _answers++;
    if (!correct) {
      _streak = 0;
      if (++_misses >= missesToComfort) {
        _misses = 0;
        return AurudoMove.comfort;
      }
      return null;
    }
    _misses = 0;
    _streak++;
    if (_streak % streakToCelebrate == 0) return AurudoMove.celebrate;
    final last = _lastSmall;
    if (_answers == 1 || last == null || now.difference(last) >= cooldown) {
      _lastSmall = now;
      return AurudoMove.correct;
    }
    return null;
  }

  void reset() {
    _streak = _misses = _answers = 0;
    _lastSmall = null;
  }
}
