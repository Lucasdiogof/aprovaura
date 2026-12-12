import 'flashcard_journal_backend.dart';

/// Fora da Web não há IndexedDB.
TransactionalKv? openFlashcardKv() => null;
