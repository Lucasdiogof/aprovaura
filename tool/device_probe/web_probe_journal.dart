// Sonda Web (NAO faz parte do app): duas abas gravam avaliações no MESMO diário com o armazenamento real
// (IndexedDB + Web Locks). Invariante: toda chamada de record() que retornou OK está no diário (pending == soma dos OK).
// ?nolock=1 remove só o lock. Dados sintéticos.
import 'dart:async';
import 'package:aura/features/flashcards/data/flashcard_offline_store.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web/web.dart' as web;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final q = Uri.base.queryParameters;
  final tab = q['tab']!;
  const owner = 'web-probe-owner';
  final prefs = await SharedPreferences.getInstance();
  final store = FlashcardOfflineStore(
    prefs,
    owner,
    tabLock: q['nolock'] == '1' ? <T>(String n, Future<T> Function() a) => a() : null,
  );
  final ls = web.window.localStorage;
  ls.setItem('probe.ready.$tab', '1');
  var last = '';
  while (true) {
    final g = ls.getItem('probe.go');
    if (g == null || g == last) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      continue;
    }
    last = g;
    while (DateTime.now().millisecondsSinceEpoch < int.parse(g)) {}
    if (tab == 'A') {
      final old = await store.pending();
      await store.reconcile(FlashcardReviewReceipt(accepted: {for (final e in old) e.id}, duplicates: {}, rejected: {}));
      await store.start(
        FlashcardSavedSession(
          id: 'probe-$g', locale: 'pt-BR', scope: const FlashcardScope(category: 'enem'), createdAt: DateTime.now().toUtc(),
          cards: [for (var i = 1; i <= 60; i++) Flashcard(id: 'FC-probe-$i', nodeId: 'n', subject: 'p', front: 'F', back: 'B', schedule: const FlashcardSchedule(), requestedLocaleServed: true)],
        ),
        allowed: () => true,
      );
      ls.setItem('probe.started', g);
    } else {
      while (ls.getItem('probe.started') != g) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    }
    var ok = 0, conflicts = 0, n = 0;
    while (true) {
      final s = await store.readSession('pt-BR');
      if (s == null || s.index >= s.cards.length) break;
      try {
        await store.reveal(s);
        final c = s.cursor(s.index, true);
        await store.record(
          c,
          FlashcardReviewEvent(id: '$tab-$g-${n++}', cardId: s.cards[s.index].id, grade: FlashcardGrade.good, reviewedAt: DateTime.now().toUtc(), ownerId: owner),
          allowed: () => true,
        );
        ok++;
      } on StateError {
        conflicts++; // a outra aba avançou o cursor: erro ALTO, nada gravado
      }
    }
    ls.setItem('probe.ok.$tab', '$g:$ok:$conflicts');
  }
}
