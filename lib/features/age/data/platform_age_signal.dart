import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Faixa etária compartilhada pela LOJA (Google Play Age Signals / Apple Declared Age Range), via MethodChannel
/// nativo. [lower] e [upper] são INCLUSIVOS (upper null = sem teto, ex.: 18+). Só serve para adequar a
/// experiência no próprio app: não é enviada ao servidor nem usada para outra finalidade (termos do Play).
/// Detalhes e fontes: docs/release/AGE_SIGNALS.md.
class PlatformAgeSignal extends Equatable {
  const PlatformAgeSignal({required this.lower, this.upper});
  final int lower;
  final int? upper;

  /// null/ausente: o usuário não compartilhou, indisponível ou erro. Nunca bloqueia nada.
  static PlatformAgeSignal? fromMap(Object? m) {
    if (m is! Map || m['status'] != 'shared') return null;
    final lower = m['lower'];
    final upper = m['upper'];
    if (lower is! int) return null;
    return PlatformAgeSignal(lower: lower, upper: upper is int ? upper : null);
  }

  @override
  List<Object?> get props => [lower, upper];
}

abstract class PlatformAgeSignalSource {
  /// null quando não há sinal (plataforma sem suporte, não compartilhado, indisponível, erro ou demora).
  Future<PlatformAgeSignal?> read();
}

class MethodChannelAgeSignalSource implements PlatformAgeSignalSource {
  const MethodChannelAgeSignalSource({
    this.channel = const MethodChannel('aprovaura/age_signals'),
    this.supported,
  });
  final MethodChannel channel;

  /// Só para teste; por padrão: Android ou iOS (nunca web).
  final bool? supported;

  @override
  Future<PlatformAgeSignal?> read() async {
    final ok =
        supported ??
        (!kIsWeb &&
            (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS));
    if (!ok) return null;
    try {
      final r = await channel
          .invokeMethod<Object?>('read')
          .timeout(const Duration(seconds: 15));
      return PlatformAgeSignal.fromMap(r);
    } catch (_) {
      return null; // indisponível não bloqueia
    }
  }
}

int ageOn(DateTime birth, DateTime now) {
  var y = now.year - birth.year;
  if (now.month < birth.month ||
      (now.month == birth.month && now.day < birth.day)) {
    y--;
  }
  return y;
}

/// A data autodeclarada faz a pessoa MAIS VELHA do que a faixa que a loja informa (ex.: declarou 20 anos, a loja
/// diz 13-15). Declarar-se mais novo que a loja não é conflito (o lado conservador prevalece).
bool declaredOlderThanSignal(
  DateTime birth,
  PlatformAgeSignal signal,
  DateTime now,
) {
  final upper = signal.upper;
  return upper != null && ageOn(birth, now) > upper;
}
