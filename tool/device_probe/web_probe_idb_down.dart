// Sonda Web (NAO faz parte do app): IndexedDB indisponivel numa sessao e de volta na seguinte, com eventos pendentes
// da sessao anterior. ?phase=1 grava 3 avaliacoes (IndexedDB ok); ?phase=2 remove indexedDB antes de abrir o diario e grava 2;
// ?phase=3 (IndexedDB ok) le tudo e consolida. Invariante: nenhuma avaliacao confirmada some. Dados sinteticos.
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:aura/features/flashcards/data/flashcard_offline_store.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web/web.dart' as web;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final phase = Uri.base.queryParameters['phase']!;
  const owner = 'web-probe-owner';
  if (phase == '2') {
    globalContext.callMethod('eval'.toJS, 'Object.defineProperty(window,"indexedDB",{value:undefined,configurable:true})'.toJS);
  }
  final prefs = await SharedPreferences.getInstance();
  final store = FlashcardOfflineStore(prefs, owner);
  final ls = web.window.localStorage;
  Future<void> rate(int n, String tag) async {
    await store.start(
      FlashcardSavedSession(
        id: 'probe-$phase', locale: 'pt-BR', scope: const FlashcardScope(category: 'enem'), createdAt: DateTime.now().toUtc(),
        cards: [for (var i = 1; i <= n; i++) Flashcard(id: 'FC-probe-$i', nodeId: 'n', subject: 'p', front: 'F', back: 'B', schedule: const FlashcardSchedule(), requestedLocaleServed: true)],
      ),
      allowed: () => true,
    );
    for (var i = 0; i < n; i++) {
      final s = (await store.readSession('pt-BR'))!;
      await store.reveal(s);
      await store.record(
        s.cursor(s.index, true),
        FlashcardReviewEvent(id: 'p$phase-$tag-$i', cardId: s.cards[s.index].id, grade: FlashcardGrade.good, reviewedAt: DateTime.now().toUtc(), ownerId: owner),
        allowed: () => true,
      );
    }
  }

  String res;
  try {
    if (phase == '1') await rate(3, 'a');
    if (phase == '2') await rate(2, 'b');
    final ids = [for (final e in await store.pending()) e.id];
    if (phase == '3') {
      await store.reconcile(const FlashcardReviewReceipt(accepted: {}, duplicates: {}, rejected: {})); // forca gravacao consolidada
    }
    res = 'idb=${web.window.has('indexedDB') && !(web.window['indexedDB']).isUndefinedOrNull};pending=${ids.join(",")};legacyKey=${ls.getItem('flutter.offline.v1.fc.journal.$owner') != null}';
  } catch (e) {
    res = 'ERRO:$e';
  }
  ls.setItem('probe.result.$phase', res);
  web.document.body!.textContent = 'probe $phase: $res';
}
