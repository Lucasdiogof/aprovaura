import 'package:flutter_test/flutter_test.dart';
import 'package:aura/features/aurudo_character/domain/aurudo_reaction_policy.dart';

void main() {
  final t0 = DateTime(2026, 12, 11, 10);
  DateTime at(int s) => t0.add(Duration(seconds: s));

  test('1º acerto reage; acertos seguintes dentro do cooldown não', () {
    final p = AurudoReactionPolicy();
    expect(p.onAnswer(correct: true, now: at(0)), AurudoMove.correct);
    expect(p.onAnswer(correct: true, now: at(5)), isNull);
  });

  test('a cada 3 acertos seguidos comemora, mesmo no cooldown', () {
    final p = AurudoReactionPolicy();
    final moves = [
      for (var i = 0; i < 6; i++) p.onAnswer(correct: true, now: at(i)),
    ];
    expect(moves, [
      AurudoMove.correct,
      null,
      AurudoMove.celebrate,
      null,
      null,
      AurudoMove.celebrate,
    ]);
  });

  test('2 erros seguidos acolhem; um erro sozinho não', () {
    final p = AurudoReactionPolicy();
    expect(p.onAnswer(correct: false, now: at(0)), isNull);
    expect(p.onAnswer(correct: true, now: at(1)), AurudoMove.correct);
    expect(p.onAnswer(correct: false, now: at(2)), isNull);
    expect(p.onAnswer(correct: false, now: at(3)), AurudoMove.comfort);
    expect(p.streak, 0);
  });

  test('passado o cooldown, um acerto volta a reagir', () {
    final p = AurudoReactionPolicy(cooldown: const Duration(seconds: 20));
    p.onAnswer(correct: true, now: at(0));
    p.onAnswer(correct: false, now: at(1));
    expect(p.onAnswer(correct: true, now: at(10)), isNull);
    expect(p.onAnswer(correct: false, now: at(15)), isNull);
    expect(p.onAnswer(correct: true, now: at(25)), AurudoMove.correct);
  });
}
