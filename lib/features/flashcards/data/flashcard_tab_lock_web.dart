import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

JSObject? get _locks {
  final v = (web.window.navigator as JSObject)['locks'];
  return v.isUndefinedOrNull ? null : v as JSObject;
}

/// False where the Web Locks API is missing (old browsers, insecure origins).
bool get tabLockSupported => _locks != null;

/// Cross-tab mutual exclusion (Web Locks API, exclusive). Without the API it
/// degrades to running [action] directly; the store then still reloads
/// before each operation, which narrows but cannot close the race.
Future<T> withTabLock<T>(String name, Future<T> Function() action) {
  final locks = _locks;
  if (locks == null) return action();
  final done = Completer<T>();
  final callback = ((JSAny? _) {
    return (() async {
      try {
        done.complete(await action());
      } catch (e, s) {
        done.completeError(e, s);
      }
      return null as JSAny?;
    })().toJS;
  }).toJS;
  locks.callMethod<JSAny?>('request'.toJS, name.toJS, callback);
  return done.future;
}
