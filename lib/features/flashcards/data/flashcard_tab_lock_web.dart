import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'flashcard_lease_lock.dart';

class _LocalStorageLease implements LeaseStorage {
  @override
  String? read(String key) => web.window.localStorage.getItem(key);
  @override
  void write(String key, String value) =>
      web.window.localStorage.setItem(key, value);
  @override
  void remove(String key) => web.window.localStorage.removeItem(key);
}

JSObject? get _locks {
  final v = (web.window.navigator as JSObject)['locks'];
  return v.isUndefinedOrNull ? null : v as JSObject;
}

/// False where the Web Locks API is missing (old browsers, insecure origins).
bool get tabLockSupported => _locks != null;

/// Cross-tab mutual exclusion (Web Locks API, exclusive). Without the API it
/// uses a localStorage lease and fails loudly (never runs unlocked) if the
/// lease cannot be obtained.
Future<T> withTabLock<T>(String name, Future<T> Function() action) {
  final locks = _locks;
  if (locks == null) return withLeaseLock(_LocalStorageLease(), name, action);
  final done = Completer<T>();
  final callback = ((JSAny? _) {
    return (() async {
      try {
        final r = await action();
        // localStorage propagates between processes asynchronously: keep the
        // lock briefly so the next tab reads what this one just wrote.
        await Future<void>.delayed(const Duration(milliseconds: 15));
        done.complete(r);
      } catch (e, s) {
        done.completeError(e, s);
      }
      return null as JSAny?;
    })().toJS;
  }).toJS;
  locks.callMethod<JSAny?>('request'.toJS, name.toJS, callback);
  return done.future;
}
