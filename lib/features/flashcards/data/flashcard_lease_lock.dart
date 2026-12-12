import 'dart:async';
import 'dart:math';

/// Armazenamento síncrono compartilhado entre abas (localStorage na Web).
abstract interface class LeaseStorage {
  String? read(String key);
  void write(String key, String value);
  void remove(String key);
}

/// Exclusão mútua entre abas SEM Web Locks (navegador antigo ou origem sem
/// HTTPS): lease em localStorage com confirmação após um intervalo (leituras e
/// escritas são síncronas e ordenadas entre abas). Melhor esforço: se não
/// conseguir o lease no prazo, LANÇA em vez de seguir sem exclusão, de modo
/// que a avaliação falha de forma visível e nunca se perde em silêncio.
Future<T> withLeaseLock<T>(
  LeaseStorage storage,
  String name,
  Future<T> Function() action, {
  String? tabId,
  DateTime Function()? now,
  Duration wait = const Duration(seconds: 5),
  Duration ttl = const Duration(seconds: 10),
  Duration settle = const Duration(milliseconds: 25),
}) async {
  final clock = now ?? DateTime.now;
  final me =
      tabId ?? '${clock().microsecondsSinceEpoch}-${Random().nextInt(1 << 30)}';
  final key = 'aura-lease:$name';
  final deadline = clock().add(wait);
  while (true) {
    final cur = storage.read(key);
    final expired =
        cur == null ||
        (int.tryParse(cur.split('|').last) ?? 0) <
            clock().millisecondsSinceEpoch;
    if (expired) {
      storage.write(key, '$me|${clock().add(ttl).millisecondsSinceEpoch}');
      await Future<void>.delayed(settle);
      if (storage.read(key)?.startsWith('$me|') ?? false) break;
    }
    if (clock().isAfter(deadline)) {
      throw StateError('flashcard_lock_unavailable');
    }
    await Future<void>.delayed(
      Duration(milliseconds: 10 + Random().nextInt(25)),
    );
  }
  try {
    return await action();
  } finally {
    if (storage.read(key)?.startsWith('$me|') ?? false) storage.remove(key);
  }
}
