import 'package:aura/features/flashcards/data/flashcard_journal_backend.dart';
import 'package:aura/features/flashcards/data/flashcard_offline_store.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Kv implements TransactionalKv {
  final m = <String, String>{};
  bool dropWrites = false;
  @override
  Future<String?> get(String k) async => m[k];
  @override
  Future<void> put(String k, String v) async {
    if (!dropWrites) m[k] = v;
  }

  @override
  Future<void> remove(String k) async => m.remove(k);
}

const _legacy =
    '{"pending":[{"id":"old-1","flashcard_id":"FC-x-1","grade":3,"reviewed_at":"2027-01-01T10:00:00.000Z","content_version":1,"owner_id":"mig-A"}],"rejected":{}}';

void main() {
  late _Kv kv;
  late SharedPreferences prefs;
  const key = '${flashcardJournalPrefix}mig-A';

  setUp(() async {
    SharedPreferences.setMockInitialValues({key: _legacy});
    prefs = await SharedPreferences.getInstance();
    kv = _Kv();
  });

  test('le o diario antigo enquanto nao ha registro novo', () async {
    final b = MigratingJournalBackend(kv, prefs);
    expect(await b.read('mig-A'), _legacy);
    expect(prefs.getString(key), _legacy, reason: 'leitura nao apaga nada');
  });

  test(
    'primeira gravacao confirmada migra e so entao apaga a chave antiga',
    () async {
      final store = FlashcardOfflineStore(
        prefs,
        'mig-A',
        journal: MigratingJournalBackend(kv, prefs),
      );
      expect([for (final e in await store.pending()) e.id], ['old-1']);
      await store.reconcile(
        const FlashcardReviewReceipt(
          accepted: {},
          duplicates: {},
          rejected: {'old-1': 'flashcard_unavailable'},
        ),
      );
      expect(kv.m['mig-A'], isNotNull);
      expect(prefs.getString(key), isNull);
      expect((await store.rejected()).keys, [
        'old-1',
      ], reason: 'rejeicao migrada, nada some');
    },
  );

  test('gravacao nao confirmada LANCA e preserva o diario antigo', () async {
    kv.dropWrites = true;
    final b = MigratingJournalBackend(kv, prefs);
    await expectLater(
      b.write('mig-A', '{"pending":[],"rejected":{}}'),
      throwsStateError,
    );
    expect(prefs.getString(key), _legacy);
  });

  test('apagar conta remove nos dois lugares', () async {
    final b = MigratingJournalBackend(kv, prefs);
    await b.write('mig-A', '{"pending":[],"rejected":{}}');
    await b.delete('mig-A');
    expect(kv.m, isEmpty);
    expect(prefs.getString(key), isNull);
  });

  test(
    'IndexedDB indisponivel numa sessao e de volta na seguinte: nenhuma avaliacao some',
    () async {
      // Sessao 1 (IndexedDB ok): evento pendente "ev-idb" gravado no novo armazenamento.
      kv.m['mig-A'] =
          '{"pending":[{"id":"ev-idb","flashcard_id":"FC-x-2","grade":3,"reviewed_at":"2027-01-01T09:00:00.000Z","content_version":1,"owner_id":"mig-A"}],"rejected":{}}';
      // Sessao 2 (sem IndexedDB): avaliacao "old-1" caiu no armazenamento antigo.
      final b = MigratingJournalBackend(kv, prefs);
      final merged = await b.read('mig-A');
      expect(merged, contains('ev-idb'));
      expect(merged, contains('old-1'));
      // Sessao 3 (IndexedDB de volta): a primeira gravacao grava a uniao e limpa o antigo.
      final store = FlashcardOfflineStore(prefs, 'mig-A', journal: b);
      expect(
        [for (final e in await store.pending()) e.id],
        ['ev-idb', 'old-1'],
      );
      await store.reconcile(
        const FlashcardReviewReceipt(
          accepted: {},
          duplicates: {},
          rejected: {},
        ),
      );
      expect(prefs.getString(key), isNull);
      expect(kv.m['mig-A'], allOf(contains('ev-idb'), contains('old-1')));
    },
  );
}
