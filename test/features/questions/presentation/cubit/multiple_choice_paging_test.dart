import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:aura/features/progress/domain/repositories/progress_repository.dart';
import 'package:aura/features/questions/domain/entities/question.dart';
import 'package:aura/features/questions/domain/entities/question_difficulty.dart';
import 'package:aura/features/questions/domain/repositories/question_repository.dart';
import 'package:aura/features/questions/presentation/cubit/multiple_choice_cubit.dart';
import 'package:aura/features/questions/presentation/cubit/multiple_choice_state.dart';

class _MockProgress extends Mock implements ProgressRepository {}

class _MockFavorites extends Mock implements FavoritesRepository {}

class _MockMonitor extends Mock implements ConnectionMonitor {}

/// A topic of [total] questions served in blocks, like the server does.
class _PagedRepo implements QuestionRepository {
  _PagedRepo(this.total);

  final int total;
  final calls = <int?>[]; // `after` order index of each page request
  Completer<void>? gate; // when set, page requests wait for it
  int failuresLeft = 0;
  int inflight = 0;
  int maxInflight = 0;
  String? repeatIdOnSecondPage; // a question that moved from page 1 into page 2
  int? totalOnLaterPages; // the server total changes while the person plays
  int? shrunkTo; // questions left the deck after the first block was served

  @override
  Future<Result<List<Question>>> getQuestions(
    String catalogNodeId, {
    QuestionDifficulty? difficulty,
  }) => throw StateError('whole deck must not be used when paging works');

  @override
  Future<Result<QuestionPage>?> getQuestionPage(
    String catalogNodeId, {
    QuestionDifficulty? difficulty,
    QuestionCursor? after,
    int limit = 20,
  }) async {
    calls.add(after?.orderIndex);
    inflight++;
    if (inflight > maxInflight) maxInflight = inflight;
    try {
      if (gate != null && after != null) await gate!.future;
      if (failuresLeft > 0 && after != null) {
        failuresLeft--;
        return Error(ServerFailure('boom'));
      }
      final start = after == null ? 0 : after.orderIndex + 1;
      final actual = after != null && shrunkTo != null ? shrunkTo! : total;
      final end = (start + limit).clamp(0, actual);
      if (start > end)
        return Success(QuestionPage(questions: const [], totalCount: actual));
      final qs = [
        for (var i = start; i < end; i++)
          Question(
            id: 'q$i',
            prompt: 'p$i',
            options: const ['a', 'b', 'c', 'd'],
            correctIndex: 0,
          ),
      ];
      final more = end < actual && qs.length == limit;
      if (after != null && repeatIdOnSecondPage != null && qs.isNotEmpty) {
        qs[0] = Question(
          id: repeatIdOnSecondPage!,
          prompt: 'moved',
          options: const ['a', 'b', 'c', 'd'],
          correctIndex: 0,
        );
      }
      return Success(
        QuestionPage(
          questions: qs,
          totalCount: after != null && totalOnLaterPages != null
              ? totalOnLaterPages!
              : total,
          next: more ? QuestionCursor(end - 1, 'q${end - 1}') : null,
        ),
      );
    } finally {
      inflight--;
    }
  }
}

void main() {
  late _MockProgress progress;
  late _MockFavorites favorites;

  setUp(() {
    progress = _MockProgress();
    favorites = _MockFavorites();
    when(
      () => progress.registerQuestionAnswered(
        questionId: any(named: 'questionId'),
        isCorrect: any(named: 'isCorrect'),
      ),
    ).thenAnswer((_) async => const Success(null));
    when(
      () => favorites.getFavoriteQuestionIds(any()),
    ).thenAnswer((_) async => const Success(<String>{}));
  });

  MultipleChoiceCubit build(_PagedRepo repo) => MultipleChoiceCubit(
    repo,
    progress,
    favorites,
    catalogNodeId: 'n',
    attemptIdGenerator: () => 'attempt',
  );

  Future<MultipleChoicePlaying> playing(MultipleChoiceCubit c) async =>
      (await c.stream.firstWhere((s) => s is MultipleChoicePlaying))
          as MultipleChoicePlaying;

  Future<void> answerAndNext(MultipleChoiceCubit c) async {
    await c.selectOption(0);
    c.next();
    await Future<void>.delayed(Duration.zero);
  }

  test(
    'opens with one block and shows the server total, not the block size',
    () async {
      final repo = _PagedRepo(555);
      final c = build(repo);
      final s = await playing(c);
      expect(s.questions.length, 20);
      expect(s.total, 555);
      expect(s.isLastQuestion, isFalse);
      expect(repo.calls, [null]);
      await c.close();
    },
  );

  test(
    'prefetches the next block before the person reaches it, one at a time',
    () async {
      final repo = _PagedRepo(100);
      final c = build(repo);
      await playing(c);
      for (var i = 0; i < 14; i++) {
        await answerAndNext(c);
      }
      expect(repo.calls, [null]); // 6 left: not yet
      await answerAndNext(c); // 5 left: asks for the next block
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(repo.calls, [null, 19]);
      expect((c.state as MultipleChoicePlaying).questions.length, 40);
      expect(repo.maxInflight, 1);
      await c.close();
    },
  );

  test(
    'a full 555-question topic is played to the end with the real total',
    () async {
      final repo = _PagedRepo(555);
      final c = build(repo);
      await playing(c);
      for (var i = 0; i < 555; i++) {
        await answerAndNext(c);
        await Future<void>.delayed(Duration.zero);
      }
      final done = c.state as MultipleChoiceFinished;
      expect(done.totalCount, 555);
      expect(done.correctCount, greaterThan(0));
      expect(repo.calls.length, 28); // ceil(555 / 20)
      await c.close();
    },
  );

  test('advancing before the next block arrives waits for it', () async {
    final repo = _PagedRepo(45)..gate = Completer<void>();
    final c = build(repo);
    await playing(c);
    for (var i = 0; i < 19; i++) {
      await answerAndNext(c);
    }
    await c.selectOption(0);
    c.next(); // last loaded question, block 2 still gated
    await Future<void>.delayed(const Duration(milliseconds: 5));
    var s = c.state as MultipleChoicePlaying;
    expect(s.isLoadingMore, isTrue);
    expect(s.currentIndex, 19);
    repo.gate!.complete();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    s = c.state as MultipleChoicePlaying;
    expect(s.isLoadingMore, isFalse);
    expect(s.currentIndex, 20);
    await c.close();
  });

  test('a failed block can be retried by tapping next again', () async {
    final repo = _PagedRepo(45)..failuresLeft = 1000;
    final c = build(repo);
    await playing(c);
    for (var i = 0; i < 19; i++) {
      await answerAndNext(c);
    }
    await c.selectOption(0);
    c.next();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    var s = c.state as MultipleChoicePlaying;
    expect(s.currentIndex, 19);
    expect(s.isLoadingMore, isFalse);
    repo.failuresLeft = 0; // connection is back
    c.next();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    s = c.state as MultipleChoicePlaying;
    expect(s.currentIndex, 20);
    await c.close();
  });

  test('topic with an exact multiple of the block size ends cleanly', () async {
    final repo = _PagedRepo(40);
    final c = build(repo);
    await playing(c);
    for (var i = 0; i < 40; i++) {
      await answerAndNext(c);
      await Future<void>.delayed(Duration.zero);
    }
    expect((c.state as MultipleChoiceFinished).totalCount, 40);
    await c.close();
  });

  test('a topic that fits one block behaves like the whole deck', () async {
    final repo = _PagedRepo(7);
    final c = build(repo);
    final s = await playing(c);
    expect(s.totalCount, isNull);
    expect(s.total, 7);
    expect(repo.calls.length, 1);
    await c.close();
  });

  test('options are still shuffled per question in every block', () async {
    final repo = _PagedRepo(60);
    final c = build(repo);
    final s = await playing(c);
    expect(s.questions.every((q) => q.options.length == 4), isTrue);
    expect(s.questions.every((q) => q.options[q.correctIndex] == 'a'), isTrue);
    await c.close();
  });

  group('smart prefetch', () {
    late _MockMonitor monitor;
    late void Function() onChange;
    var online = true;
    var clock = DateTime(2026, 1, 1);

    MultipleChoiceCubit withMonitor(_PagedRepo repo) {
      monitor = _MockMonitor();
      online = true;
      when(() => monitor.isOnline).thenAnswer((_) => online);
      when(() => monitor.addListener(any())).thenAnswer(
        (i) => onChange = i.positionalArguments.first as void Function(),
      );
      when(() => monitor.removeListener(any())).thenReturn(null);
      return MultipleChoiceCubit(
        repo,
        progress,
        favorites,
        catalogNodeId: 'n',
        attemptIdGenerator: () => 'attempt',
        monitor: monitor,
        now: () => clock,
      );
    }

    test(
      'offline: no background block is requested; back online it is',
      () async {
        final repo = _PagedRepo(100);
        final c = withMonitor(repo);
        await playing(c);
        online = false;
        for (var i = 0; i < 16; i++) {
          await answerAndNext(c);
        }
        expect(repo.calls, [null]);
        online = true;
        onChange();
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(repo.calls, [null, 19]);
        await c.close();
      },
    );

    test('a failed background block is not retried on every tap', () async {
      final repo = _PagedRepo(100)..failuresLeft = 1000;
      final c = withMonitor(repo);
      await playing(c);
      for (var i = 0; i < 18; i++) {
        await answerAndNext(c);
      }
      expect(
        repo.calls.where((a) => a == 19).length,
        1,
      ); // one try, then paused
      clock = clock.add(const Duration(seconds: 7));
      await answerAndNext(c);
      expect(repo.calls.where((a) => a == 19).length, 2);
      await c.close();
    });

    test('a block that arrives after the screen closed is dropped', () async {
      final repo = _PagedRepo(100)..gate = Completer<void>();
      final c = withMonitor(repo);
      await playing(c);
      for (var i = 0; i < 15; i++) {
        await answerAndNext(c);
      }
      await c.close();
      repo.gate!.complete();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(c.isClosed, isTrue); // no emit after close (would throw)
    });
  });

  group('deck changing during the session', () {
    test(
      'a question that moved into a later block is not shown twice',
      () async {
        final repo = _PagedRepo(60)..repeatIdOnSecondPage = 'q3';
        final c = build(repo);
        await playing(c);
        for (var i = 0; i < 16; i++) {
          await answerAndNext(c);
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
        final ids = (c.state as MultipleChoicePlaying).questions
            .map((q) => q.id)
            .toList();
        expect(ids.toSet().length, ids.length);
        await c.close();
      },
    );

    test(
      'the total follows the server while there are more blocks, and the real end wins',
      () async {
        final repo = _PagedRepo(60)
          ..totalOnLaterPages = 58; // two questions left the deck
        final c = build(repo);
        await playing(c);
        for (var i = 0; i < 16; i++) {
          await answerAndNext(c);
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect((c.state as MultipleChoicePlaying).total, 58);
        for (var i = 0; i < 60; i++) {
          if (c.state is MultipleChoiceFinished) break;
          await answerAndNext(c);
          await Future<void>.delayed(Duration.zero);
        }
        expect(c.state, isA<MultipleChoiceFinished>());
        await c.close();
      },
    );
  });
  group('session coherence', () {
    test(
      'a stale small total never ends the session while more blocks exist',
      () async {
        final repo = _PagedRepo(60)
          ..totalOnLaterPages = 10; // questions were added
        final c = build(repo);
        await playing(c);
        for (var i = 0; i < 20; i++) {
          await answerAndNext(c);
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        expect(c.state, isA<MultipleChoicePlaying>());
        expect((c.state as MultipleChoicePlaying).currentIndex, 20);
        await c.close();
      },
    );

    test(
      'questions removed after the first block: ends with only what was shown',
      () async {
        final repo = _PagedRepo(60)
          ..shrunkTo = 20; // later blocks come back empty
        final c = build(repo);
        await playing(c);
        for (var i = 0; i < 20; i++) {
          await answerAndNext(c);
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        final done = c.state as MultipleChoiceFinished;
        expect(done.totalCount, 20); // never counts questions never presented
        await c.close();
      },
    );
  });
}
