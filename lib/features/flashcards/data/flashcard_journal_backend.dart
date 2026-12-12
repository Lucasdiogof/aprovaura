import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Onde o diário de revisões (um JSON por dono) é lido e gravado. O diário é o
/// único dado que NÃO pode ser perdido; por isso tem backend próprio.
abstract interface class FlashcardJournalBackend {
  Future<String?> read(String owner);

  /// Grava e só retorna depois de a gravação estar confirmada; lança se não.
  Future<void> write(String owner, String json);
  Future<void> delete(String owner);
}

const flashcardJournalPrefix = 'offline.v1.fc.journal.';

/// Android/iOS/testes: SharedPreferences (Android usa commit() síncrono).
class PrefsJournalBackend implements FlashcardJournalBackend {
  PrefsJournalBackend(this._prefs);
  final SharedPreferences _prefs;

  @override
  Future<String?> read(String owner) async =>
      _prefs.getString('$flashcardJournalPrefix$owner');

  @override
  Future<void> write(String owner, String json) async {
    try {
      if (!await _prefs.setString('$flashcardJournalPrefix$owner', json)) {
        throw StateError('flashcard_journal_write_failed');
      }
    } catch (_) {
      // O cache do SharedPreferences é atualizado de forma otimista: recarregar
      // antes de tratar uma gravação incerta como confirmada.
      await _prefs.reload();
      rethrow;
    }
  }

  @override
  Future<void> delete(String owner) async {
    if (!await _prefs.remove('$flashcardJournalPrefix$owner')) {
      throw StateError('flashcard_journal_delete_failed');
    }
  }
}

/// Armazenamento chave-valor transacional (IndexedDB na Web).
abstract interface class TransactionalKv {
  Future<String?> get(String key);
  Future<void> put(String key, String value);
  Future<void> remove(String key);
}

/// Web: o diário vive em armazenamento transacional (IndexedDB), que é
/// consistente entre abas (ao contrário de localStorage). Migra sozinho o
/// diário antigo de localStorage/SharedPreferences: a leitura cai para a chave
/// antiga enquanto não houver registro novo; a primeira gravação confirmada
/// (lida de volta) copia o diário para o novo armazenamento e só então apaga
/// a chave antiga, então nunca há um instante sem cópia dos eventos pendentes.
class MigratingJournalBackend implements FlashcardJournalBackend {
  MigratingJournalBackend(this._primary, this._legacy);
  final TransactionalKv _primary;
  final SharedPreferences _legacy;

  /// Os dois armazenamentos só coexistem se houve gravação no antigo DEPOIS da
  /// última no novo (IndexedDB indisponível numa sessão e de volta na seguinte):
  /// devolve a união dos eventos pendentes, para nenhuma avaliação sumir.
  @override
  Future<String?> read(String owner) async {
    await _legacy.reload();
    final fresh = await _primary.get(owner);
    final old = _legacy.getString('$flashcardJournalPrefix$owner');
    if (fresh == null || old == null) return fresh ?? old;
    final a = jsonDecode(fresh) as Map<String, dynamic>;
    final b = jsonDecode(old) as Map<String, dynamic>;
    final seen = {for (final e in a['pending'] as List) (e as Map)['id']};
    return jsonEncode({
      ...a,
      ...b,
      'pending': [
        ...a['pending'] as List,
        for (final e in b['pending'] as List)
          if (!seen.contains((e as Map)['id'])) e,
      ],
      'rejected': {
        ...Map<String, dynamic>.from(a['rejected'] as Map),
        ...Map<String, dynamic>.from(b['rejected'] as Map),
      },
    });
  }

  @override
  Future<void> write(String owner, String json) async {
    await _primary.put(owner, json);
    if (await _primary.get(owner) != json) {
      throw StateError('flashcard_journal_write_unconfirmed');
    }
    await _legacy.remove('$flashcardJournalPrefix$owner');
  }

  @override
  Future<void> delete(String owner) async {
    await _primary.remove(owner);
    await _legacy.remove('$flashcardJournalPrefix$owner');
  }
}
