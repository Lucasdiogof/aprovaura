// Sonda de durabilidade em aparelho/emulador: NÃO faz parte do app. Dados 100% sintéticos.
// Fase 0 grava 3 avaliações offline e fica parada; o operador dá `adb shell am force-stop`.
// Fase 1 (reabertura) confere retomada, UUIDs e journal, conclui, sincroniza e testa troca de conta.
import 'dart:async';
import 'package:aura/features/flashcards/data/flashcard_offline_store.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void p(String m) => debugPrint('PROBE $m');

Flashcard card(int i) => Flashcard(
  id: 'FC-probe-$i', nodeId: 'n', subject: 'probe', front: 'F$i', back: 'B$i',
  schedule: const FlashcardSchedule(), requestedLocaleServed: true,
);

FlashcardReviewEvent ev(String id, String cardId, String owner) => FlashcardReviewEvent(
  id: id, cardId: cardId, grade: FlashcardGrade.good, reviewedAt: DateTime.now().toUtc(), ownerId: owner,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  const a = 'probe-owner-A', b = 'probe-owner-B';
  final store = FlashcardOfflineStore(prefs, a);
  final phase = prefs.getInt('probe.phase') ?? 0;
  p('phase=$phase');
  if (phase == 0) {
    final s = FlashcardSavedSession(
      id: 'probe-session', locale: 'pt-BR', scope: const FlashcardScope(category: 'enem'),
      cards: [for (var i = 1; i <= 5; i++) card(i)], createdAt: DateTime.now().toUtc(),
    );
    await store.start(s, allowed: () => true);
    var cur = s;
    final ids = <String>[];
    for (var i = 0; i < 3; i++) {
      await store.reveal(cur);
      cur = cur.cursor(i, true);
      final e = ev('00000000-0000-4000-8000-00000000000${i + 1}', cur.cards[i].id, a);
      await store.record(cur, e, allowed: () => true);
      ids.add(e.id);
      cur = cur.cursor(i + 1, false);
    }
    await prefs.setInt('probe.phase', 1);
    p('P1 recorded ids=${ids.join(",")} pending=${(await store.pending()).length}');
    p('P1 READY_FOR_FORCE_STOP');
    await Completer<void>().future;
  } else {
    final s = await store.readSession('pt-BR');
    final pend = await store.pending();
    p('P2 resume index=${s?.index} revealed=${s?.revealed} ratings=${s?.ratings.length} pending=${pend.length} ids=${pend.map((e) => e.id).join(",")}');
    // Isolamento por conta: outro dono não vê sessão nem pendências.
    final other = FlashcardOfflineStore(prefs, b);
    p('P2 otherOwner session=${await other.readSession('pt-BR')} pending=${(await other.pending()).length}');
    // Conclui o resto offline.
    var cur = s!;
    while (cur.index < cur.cards.length) {
      await store.reveal(cur);
      cur = cur.cursor(cur.index, true);
      final n = (await store.pending()).length + 1;
      final e = ev('00000000-0000-4000-8000-00000000000$n', cur.cards[cur.index].id, a);
      await store.record(cur, e, allowed: () => true);
      cur = cur.cursor(cur.index + 1, false);
    }
    p('P2 finished pending=${(await store.pending()).length}');
    // Sincronização com recibo: 1 aceito, 1 duplicado, 1 rejeitado; 2 ficam pendentes (falha de rede parcial).
    final all = await store.pending();
    await store.reconcile(FlashcardReviewReceipt(
      accepted: {all[0].id}, duplicates: {all[1].id}, rejected: {all[2].id: 'flashcard_unavailable'},
    ));
    p('P2 afterReceipt pending=${(await store.pending()).length} rejected=${(await store.rejected()).length}');
    // Perda de acesso: corpos protegidos somem, pendências permanecem.
    await store.clearDeck();
    p('P2 afterClearDeck session=${await store.readSession('pt-BR')} pending=${(await store.pending()).length}');
    await prefs.setInt('probe.phase', 2);
    p('P2 DONE');
    await Completer<void>().future;
  }
}
