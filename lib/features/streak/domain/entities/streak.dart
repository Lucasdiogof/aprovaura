import 'package:equatable/equatable.dart';

/// What the Home streak card shows: [fire] = study streak alive, [ice] = days
/// gone by without studying, [none] = never studied (no number is invented).
enum StreakPhase { none, fire, ice }

class StreakStatus extends Equatable {
  const StreakStatus(this.phase, this.days);

  static const none = StreakStatus(StreakPhase.none, 0);

  final StreakPhase phase;

  /// Fire: streak length. Ice: consecutive full days without studying.
  final int days;

  @override
  List<Object?> get props => [phase, days];
}

class Streak extends Equatable {
  const Streak({
    required this.currentStreak,
    required this.longestStreak,
    required this.streakBreakVersion,
    required this.seenStreakBreakVersion,
    this.lastActivityDate,
    this.lastBrokenStreak,
  });

  static const initial = Streak(
    currentStreak: 0,
    longestStreak: 0,
    streakBreakVersion: 0,
    seenStreakBreakVersion: 0,
  );

  final int currentStreak;
  final int longestStreak;
  final DateTime? lastActivityDate;
  final int? lastBrokenStreak;
  final int streakBreakVersion;
  final int seenStreakBreakVersion;

  bool get hasUnseenBreak => streakBreakVersion > seenStreakBreakVersion;

  /// Whether today's activity is already counted. The server dates the
  /// streak in America/Sao_Paulo (UTC-3, no daylight saving since 2019),
  /// so "today" is taken in that same zone, not the device's.
  bool isActiveToday({DateTime? now}) {
    final last = lastActivityDate;
    if (last == null) return false;
    final today = (now ?? DateTime.now()).toUtc().subtract(
      const Duration(hours: 3),
    );
    return last.year == today.year &&
        last.month == today.month &&
        last.day == today.day;
  }

  /// Which card state applies at [now] (taken in America/Sao_Paulo, the zone
  /// the server dates the streak in).
  ///
  /// The server only zeroes the streak once 2+ calendar days passed since the
  /// last activity, so yesterday's activity still leaves today open: fire,
  /// never ice. Days without studying count only the days that already ended
  /// (today never counts), which is `today - last - 1`; a streak the server
  /// has not zeroed yet but that is already that stale reads as ice too, so
  /// the card agrees with what the next refresh will say.
  StreakStatus statusAt({DateTime? now}) {
    final last = lastActivityDate;
    if (last == null) {
      return currentStreak > 0
          ? StreakStatus(StreakPhase.fire, currentStreak)
          : StreakStatus.none;
    }
    final br = (now ?? DateTime.now()).toUtc().subtract(
      const Duration(hours: 3),
    );
    final today = DateTime.utc(br.year, br.month, br.day);
    final lastDay = DateTime.utc(last.year, last.month, last.day);
    final since = today.difference(lastDay).inDays;
    if (currentStreak > 0 && since <= 1) {
      return StreakStatus(StreakPhase.fire, currentStreak);
    }
    final missed = since - 1;
    return missed >= 1
        ? StreakStatus(StreakPhase.ice, missed)
        : StreakStatus.none;
  }

  Streak copyWith({int? seenStreakBreakVersion}) => Streak(
    currentStreak: currentStreak,
    longestStreak: longestStreak,
    lastActivityDate: lastActivityDate,
    lastBrokenStreak: lastBrokenStreak,
    streakBreakVersion: streakBreakVersion,
    seenStreakBreakVersion:
        seenStreakBreakVersion ?? this.seenStreakBreakVersion,
  );

  @override
  List<Object?> get props => [
    currentStreak,
    longestStreak,
    lastActivityDate,
    lastBrokenStreak,
    streakBreakVersion,
    seenStreakBreakVersion,
  ];
}
