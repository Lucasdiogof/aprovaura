import 'package:material_ui/material_ui.dart';
import 'package:aura/features/aurudo_character/domain/aurudo_reaction_policy.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_clip_player.dart';

/// Catálogo do piloto (fase 8): cada animação aprovada uma vez, com taxa nativa (E1 60 fps,
/// E2 24 fps), família de saída (farm) e entrada com corte. Uma animação nova entra aqui e em
/// [AurudoCatalog.forMove]; as telas só falam em [AurudoMove].
///
/// Assets gerados por `tool/aurudo2/e/pack_pilot.sh`: `<set>/<px>/<nome>.mp4` (H.264 alfa
/// empilhado), `<set>/webp/<nome>.webp` (fora do git) e `aurudo2_pilot/still.webp`.
///
/// Fase 10: só os clipes de [production] vão no app (`aurudo2_pilot`, ~2,2 MB nas duas
/// resoluções). Os outros ficam em `aurudo2_lab`, versionados mas fora do pubspec: as telas
/// não os usam (onboarding e questões sem o 2.0, farm desligado). Os labs que precisam deles
/// recolocam as linhas do `aurudo2_lab` no pubspec, sem commitar (doc 14).
abstract final class AurudoCatalog {
  static const set = 'aurudo2_pilot';
  static const labSet = 'aurudo2_lab';
  static const _rest = Rect.fromLTRB(0.142, 0.148, 0.855, 0.9);

  static const idle = AurudoClip('idle', loop: true, set: set, rest: _rest);
  static const idleE2 = AurudoClip(
    'idle_e2',
    loop: true,
    set: labSet,
    rest: _rest,
    fps: 24,
  );
  static const greet = AurudoClip('greet', set: labSet, rest: _rest, fps: 24);
  static const correct = AurudoClip('correct', set: set, rest: _rest);
  static const comfort = AurudoClip('comfort', set: set, rest: _rest, fps: 24);
  static const celebrate = AurudoClip(
    'celebrate',
    set: set,
    rest: _rest,
    fps: 24,
  );
  static const farmOut = AurudoClip('farm_out', set: labSet, rest: _rest);
  static const farmIn = AurudoClip(
    'farm_in',
    set: labSet,
    rest: _rest,
    exit: farmOut,
  );
  static const farmLoop = AurudoClip(
    'farm_loop',
    loop: true,
    set: labSet,
    rest: _rest,
    exit: farmOut,
  );
  static const entranceSide = AurudoClip(
    'entrance_side',
    set: labSet,
    rest: _rest,
    fps: 24,
    cut: true,
  );
  static const entranceBottom = AurudoClip(
    'entrance_bottom',
    set: labSet,
    rest: _rest,
    fps: 24,
    cut: true,
  );

  static const still = 'lib/assets/mascot/$set/still.webp';

  /// O que o app usa e distribui (palco de resultado e conquistas): repouso e as três reações.
  static const production = [idle, correct, comfort, celebrate];

  static const all = [
    idle,
    idleE2,
    greet,
    correct,
    comfort,
    celebrate,
    farmIn,
    farmLoop,
    farmOut,
    entranceSide,
    entranceBottom, //
  ];

  /// Clipes renderizados pelo rig (E1); os outros vieram do Wan 2.2 (E2). As poses de repouso
  /// das duas famílias diferem em ~7% dos pixels (cor e sombreado), as do farm em ~18%.
  static const _rig = {'idle', 'correct', 'farm_in', 'farm_loop', 'farm_out'};
  static const _farm = {'farm_in', 'farm_loop', 'farm_out'};

  /// Política de transição por par (fase 9, medida nos quadros de repouso a 360 px):
  /// - entradas: corte (partem do palco vazio);
  /// - farm ↔ qualquer coisa, e dentro do farm: corte (pose de braços diferente: um fade mostra
  ///   quatro braços; dentro da família os quadros emendam);
  /// - mesma família (E1→E1, E2→E2): crossfade de 100 ms;
  /// - E1 ↔ E2: "corte suave" de 40 ms (o fade de 120 ms da fase 8 deixava o fantasma visível).
  /// Interromper um clipe no meio é sempre corte (decidido no player).
  static Duration transition(AurudoClip from, AurudoClip to) {
    if (to.cut) return Duration.zero;
    if (_farm.contains(from.name) || _farm.contains(to.name)) {
      return Duration.zero;
    }
    return _rig.contains(from.name) == _rig.contains(to.name)
        ? const Duration(milliseconds: 100)
        : const Duration(milliseconds: 40);
  }

  /// Controller do Aurudo 2.0 com a política de transição do catálogo.
  static AurudoClipController newController() => AurudoClipController(
    restClip: idle,
    idleVariations: const [],
    transition: transition,
  );

  /// Clipe principal e o que vem depois dele na fila.
  static (AurudoClip, List<AurudoClip>) forMove(AurudoMove move) =>
      switch (move) {
        AurudoMove.enter => (entranceSide, const []),
        AurudoMove.greet || AurudoMove.farewell => (greet, const []),
        AurudoMove.correct => (correct, const []),
        AurudoMove.comfort => (comfort, const []),
        AurudoMove.celebrate => (celebrate, const []),
        AurudoMove.farm => (farmIn, const [farmLoop]),
        AurudoMove.rest => (idle, const []),
      };

  /// Toca [move] no [controller] (o controller cuida da saída do farm e da volta ao idle).
  ///
  /// Por padrão espera a reação em curso voltar ao repouso (ponto seguro); [interrupt] corta na
  /// hora (o corte é seco: nunca dois corpos).
  static void play(
    AurudoClipController controller,
    AurudoMove move, {
    Map<double, VoidCallback> cues = const {},
    bool interrupt = false,
  }) {
    final (clip, then) = forMove(move);
    controller.play(clip, then: then, cues: cues, whenSafe: !interrupt);
  }

  /// Deixa carregada a animação provável de [move] (null libera).
  static void prepare(AurudoClipController controller, AurudoMove? move) =>
      controller.prepare(move == null ? null : forMove(move).$1);
}
