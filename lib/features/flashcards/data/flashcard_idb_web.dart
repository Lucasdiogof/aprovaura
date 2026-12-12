import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'flashcard_journal_backend.dart';

/// IndexedDB: cada gravação é uma transação e só conclui em `oncomplete`
/// (durável); leituras de outra aba veem sempre o último commit.
class _Idb implements TransactionalKv {
  static const _db = 'aura_flashcards', _store = 'journal';
  Future<web.IDBDatabase>? _open;

  Future<web.IDBDatabase> get _database => _open ??= _openDb();

  Future<web.IDBDatabase> _openDb() {
    final done = Completer<web.IDBDatabase>();
    final req = web.window.indexedDB.open(_db, 1);
    req.onupgradeneeded = ((web.Event _) {
      (req.result! as web.IDBDatabase).createObjectStore(_store);
    }).toJS;
    req.onsuccess = ((web.Event _) => done.complete(
      req.result! as web.IDBDatabase,
    )).toJS;
    req.onerror = ((web.Event _) => done.completeError(
      StateError('idb_open_failed'),
    )).toJS;
    req.onblocked = ((web.Event _) => done.completeError(
      StateError('idb_blocked'),
    )).toJS;
    return done.future;
  }

  Future<T> _tx<T>(
    String mode,
    web.IDBRequest Function(web.IDBObjectStore s) op,
    T Function(JSAny? r) map,
  ) async {
    final db = await _database;
    final tx = db.transaction(_store.toJS, mode);
    final done = Completer<T>();
    late T value;
    final req = op(tx.objectStore(_store));
    req.onsuccess = ((web.Event _) {
      value = map(req.result);
    }).toJS;
    tx.oncomplete = ((web.Event _) {
      done.complete(value);
    }).toJS;
    tx.onerror = ((web.Event _) => done.completeError(
      StateError('idb_tx_failed'),
    )).toJS;
    tx.onabort = ((web.Event _) => done.completeError(
      StateError('idb_tx_aborted'),
    )).toJS;
    return done.future;
  }

  @override
  Future<String?> get(String key) => _tx(
    'readonly',
    (s) => s.get(key.toJS),
    (r) => r.isUndefinedOrNull ? null : (r! as JSString).toDart,
  );

  @override
  Future<void> put(String key, String value) =>
      _tx('readwrite', (s) => s.put(value.toJS, key.toJS), (_) {});

  @override
  Future<void> remove(String key) =>
      _tx('readwrite', (s) => s.delete(key.toJS), (_) {});
}

TransactionalKv? openFlashcardKv() =>
    web.window.has('indexedDB') && !(web.window['indexedDB']).isUndefinedOrNull
    ? _Idb()
    : null;
