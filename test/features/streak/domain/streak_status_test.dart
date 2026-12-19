import 'package:flutter_test/flutter_test.dart';
import 'package:aura/features/streak/domain/entities/streak.dart';

Streak _s(int current, String? last) => Streak(
  currentStreak: current,
  longestStreak: current,
  streakBreakVersion: 0,
  seenStreakBreakVersion: 0,
  lastActivityDate: last == null ? null : DateTime.parse(last),
);

// 12:00 UTC = 09:00 in Sao Paulo, on the given date.
DateTime _at(String day) => DateTime.parse('${day}T12:00:00Z');

void main() {
  group('Streak.statusAt', () {
    test('never studied: none, no invented days', () {
      expect(_s(0, null).statusAt(now: _at('2026-12-19')), StreakStatus.none);
    });

    test('studied today: fire with the real streak', () {
      expect(
        _s(7, '2026-12-19').statusAt(now: _at('2026-12-19')),
        const StreakStatus(StreakPhase.fire, 7),
      );
    });

    test('studied yesterday only: still fire (today is not over)', () {
      expect(
        _s(30, '2026-12-18').statusAt(now: _at('2026-12-19')),
        const StreakStatus(StreakPhase.fire, 30),
      );
    });

    test('2 days ago, server zeroed: ice with 1 day (yesterday)', () {
      expect(
        _s(0, '2026-12-17').statusAt(now: _at('2026-12-19')),
        const StreakStatus(StreakPhase.ice, 1),
      );
    });

    test('last studied 4 days ago: ice with 3 days, 16 days ago: 15', () {
      expect(
        _s(0, '2026-12-15').statusAt(now: _at('2026-12-19')),
        const StreakStatus(StreakPhase.ice, 3),
      );
      expect(
        _s(0, '2026-12-03').statusAt(now: _at('2026-12-19')),
        const StreakStatus(StreakPhase.ice, 15),
      );
    });

    test('stale streak the server has not zeroed yet already reads as ice', () {
      expect(
        _s(5, '2026-12-16').statusAt(now: _at('2026-12-19')),
        const StreakStatus(StreakPhase.ice, 2),
      );
    });

    test('back to studying flips ice to fire', () {
      final before = _s(0, '2026-12-10').statusAt(now: _at('2026-12-19'));
      final after = _s(1, '2026-12-19').statusAt(now: _at('2026-12-19'));
      expect(before.phase, StreakPhase.ice);
      expect(after, const StreakStatus(StreakPhase.fire, 1));
    });

    test('day turns at midnight in Sao Paulo, not UTC', () {
      // 02:30 UTC on the 19th = 23:30 on the 18th in Sao Paulo.
      final lateNight = DateTime.parse('2026-12-19T02:30:00Z');
      expect(
        _s(3, '2026-12-17').statusAt(now: lateNight),
        const StreakStatus(StreakPhase.fire, 3),
      );
      // 03:30 UTC = 00:30 on the 19th: 17th is now 2 days back.
      final afterMidnight = DateTime.parse('2026-12-19T03:30:00Z');
      expect(
        _s(3, '2026-12-17').statusAt(now: afterMidnight),
        const StreakStatus(StreakPhase.ice, 1),
      );
    });
  });
}
