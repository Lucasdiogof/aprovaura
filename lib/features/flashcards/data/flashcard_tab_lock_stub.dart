/// Mobile/desktop: one process owns the storage, the in-process chain is enough.
Future<T> withTabLock<T>(String name, Future<T> Function() action) => action();

bool get tabLockSupported => true;
