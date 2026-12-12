import 'dart:convert';
import 'dart:io';

import 'package:aura/core/error/failures.dart';
import 'package:aura/core/network/request_guard.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contrato cliente x servidor com respostas REAIS (GoTrue + PostgREST descartaveis):
///   python supabase/tests/local/real_stack_flashcards.py --out <DIR>
///   FC_REAL_OUT=<DIR> flutter test test/features/flashcards/data/flashcard_real_contract_test.dart
/// Sem FC_REAL_OUT o teste e ignorado (nao depende de Docker na suite oficial).
void main() {
  final dir = Platform.environment['FC_REAL_OUT'];
  Object? load(String n) => jsonDecode(File('$dir/$n.json').readAsStringSync());
  final skip = dir == null ? 'defina FC_REAL_OUT (ver docs)' : null;

  test('overview real vira FlashcardNodeOverview', () {
    final rows = [
      for (final r in load('overview') as List)
        FlashcardNodeOverview.fromJson(Map<String, dynamic>.from(r as Map)),
    ];
    expect(rows.single.total, 12);
    expect(rows.single.newAvailable, 12);
    expect(rows.single.nodeTitle, 'No sintetico');
  }, skip: skip);

  test('sessao real vira Flashcard (com versao e agenda)', () {
    final deck = [
      for (final r in load('session') as List)
        Flashcard.fromJson(Map<String, dynamic>.from(r as Map)),
    ];
    expect(deck, hasLength(5));
    expect(deck.first.front, startsWith('FRENTE SINTETICA'));
    expect(deck.first.version, 1);
  }, skip: skip);

  test('recibo real e o reenvio idempotente', () {
    final r = FlashcardReviewReceipt.fromJson(
      Map<String, dynamic>.from(load('receipt') as Map),
    );
    expect(r.accepted, hasLength(5));
    final d = FlashcardReviewReceipt.fromJson(
      Map<String, dynamic>.from(load('receipt_dup') as Map),
    );
    expect(d.duplicates, hasLength(5));
    expect(d.accepted, isEmpty);
    expect(r.accepted.every(d.acknowledged), isTrue);
  }, skip: skip);

  test(
    'stats, historico, due_summary e disponibilidade no formato que a UI le',
    () {
      final s = Map<String, dynamic>.from(load('stats') as Map);
      expect((s['studied'] as num).toInt(), 5);
      expect(((s['grades_today'] as Map)['3'] as num).toInt(), 5);
      final h = (load('history') as List).cast<Map<String, dynamic>>();
      expect(h, hasLength(5));
      expect(DateTime.parse(h.first['reviewed_at'] as String), isA<DateTime>());
      expect(
        FlashcardGrade.values[(h.first['grade'] as int) - 1],
        FlashcardGrade.good,
      );
      expect(h.first['id'], isA<String>());
      expect((load('due_summary') as Map).containsKey('due_now'), isTrue);
      expect(
        ((load('node_availability') as Map)['published'] as num).toInt(),
        12,
      );
    },
    skip: skip,
  );

  test('402 real do PostgREST vira PremiumRequiredFailure', () {
    final b = Map<String, dynamic>.from(load('premium_blocked') as Map);
    final e = PostgrestException(
      message: b['message'] as String,
      code: b['code'] as String?,
      details: b['details'],
      hint: b['hint'] as String?,
    );
    expect(failureFromError(e), isA<PremiumRequiredFailure>());
  }, skip: skip);
}
