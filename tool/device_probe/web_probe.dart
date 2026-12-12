// Sonda Web (NAO faz parte do app): duas abas chamam a implementação REAL do diário
// (FlashcardOfflineStore.nextRoundRobin -> _serial -> withTabLock/navigator.locks) ao mesmo tempo.
// ?nolock=1 troca só o lock por um no-op para mostrar a corrida. Dados sintéticos.
import 'dart:async';
import 'package:aura/features/flashcards/data/flashcard_offline_store.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web/web.dart' as web;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final nolock = Uri.base.queryParameters['nolock'] == '1';
  final prefs = await SharedPreferences.getInstance();
  final store = FlashcardOfflineStore(
    prefs,
    'web-probe-owner',
    reloadBeforeEach: true,
    tabLock: nolock ? <T>(String n, Future<T> Function() a) => a() : null,
  );
  final ls = web.window.localStorage;
  final tab = Uri.base.queryParameters['tab'];
  ls.setItem('probe.ready.$tab', '1');
  var last = '';
  // Várias rodadas: cada novo valor de probe.go dispara 150 operações; probe.done.<aba> recebe esse valor.
  while (true) {
    final g = ls.getItem('probe.go');
    if (g == null || g == last) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      continue;
    }
    last = g;
    while (DateTime.now().millisecondsSinceEpoch < int.parse(g)) {}
    for (var i = 0; i < 150; i++) {
      await store.nextRoundRobin('probe-step', 1000000);
    }
    ls.setItem('probe.done.$tab', g);
  }
}
