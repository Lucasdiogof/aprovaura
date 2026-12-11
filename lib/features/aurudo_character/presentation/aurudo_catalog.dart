import 'package:material_ui/material_ui.dart';
import 'package:aura/features/aurudo_character/domain/aurudo_reaction_policy.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_clip_player.dart';

/// Catálogo do piloto (fase 8): cada animação aprovada uma vez, com taxa nativa (E1 60 fps,
/// E2 24 fps), família de saída (farm) e entrada com corte. Uma animação nova entra aqui e em
/// [AurudoCatalog.forMove]; as telas só falam em [AurudoMove].
///
/// Assets em `lib/assets/mascot/aurudo2_pilot/` (gerados por `tool/aurudo2/e/pack_pilot.sh`):
/// `<px>/<nome>.mp4` (H.264 alfa empilhado), `<nome>.webp` (fallback) e `still.webp`.
abstract final class AurudoCatalog {
  static const set = 'aurudo2_pilot';
  static const _rest = Rect.fromLTRB(0.142, 0.148, 0.855, 0.9);

  static const idle = AurudoClip('idle', loop: true, set: set, rest: _rest);
  static const idleE2 = AurudoClip(
    'idle_e2',
    loop: true,
    set: set,
    rest: _rest,
    fps: 24,
  );
  static const greet = AurudoClip('greet', set: set, rest: _rest, fps: 24);
  static const correct = AurudoClip('correct', set: set, rest: _rest);
  static const comfort = AurudoClip('comfort', set: set, rest: _rest, fps: 24);
  static const celebrate = AurudoClip(
    'celebrate',
    set: set,
    rest: _rest,
    fps: 24,
  );
  static const farmOut = AurudoClip('farm_out', set: set, rest: _rest);
  static const farmIn = AurudoClip(
    'farm_in',
    set: set,
    rest: _rest,
    exit: farmOut,
  );
  static const farmLoop = AurudoClip(
    'farm_loop',
    loop: true,
    set: set,
    rest: _rest,
    exit: farmOut,
  );
  static const entranceSide = AurudoClip(
    'entrance_side',
    set: set,
    rest: _rest,
    fps: 24,
    cut: true,
  );
  static const entranceBottom = AurudoClip(
    'entrance_bottom',
    set: set,
    rest: _rest,
    fps: 24,
    cut: true,
  );

  static const still = 'lib/assets/mascot/$set/still.webp';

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
  static void play(
    AurudoClipController controller,
    AurudoMove move, {
    Map<double, VoidCallback> cues = const {},
  }) {
    final (clip, then) = forMove(move);
    controller.play(clip, then: then, cues: cues);
  }
}
