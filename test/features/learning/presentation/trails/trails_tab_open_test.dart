import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/presentation/trails/pages/trails_pages.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../helpers/pump_app.dart';

class _Repo extends Mock implements LearningRepository {}

class _Client extends Mock implements SupabaseClient {}

/// Regressão da homologação 1.6.0: a lista de trilhas abria o detalhe SEM as ações
/// (ficha, prática, cartões); "Ler a ficha"/"Praticar" não faziam nada no app instalado.
void main() {
  testWidgets('abrir uma trilha da lista delega à navegação integrada', (
    t,
  ) async {
    final repo = _Repo();
    when(
      () => repo.listTracks(allCategories: true),
    ).thenAnswer((_) async => const Success([]));
    when(() => repo.listTracks(subject: any(named: 'subject'))).thenAnswer(
      (_) async => const Success([
        LearningTrackSummary(
          id: 'a',
          slug: 'trilha-a',
          title: 'Trilha A',
          subjects: ['matematica'],
          stepCount: 3,
        ),
      ]),
    );
    if (sl.isRegistered<LearningRepository>())
      await sl.unregister<LearningRepository>();
    sl.registerSingleton<LearningRepository>(repo);
    if (sl.isRegistered<ConnectionMonitor>())
      await sl.unregister<ConnectionMonitor>();
    sl.registerSingleton<ConnectionMonitor>(ConnectionMonitor(_Client()));
    addTearDown(() async {
      await sl.unregister<LearningRepository>();
      await sl.unregister<ConnectionMonitor>();
    });
    String? opened;
    await t.pumpApp(
      TrailsListPage(
        onOpenTrail: (ctx, slug) async {
          opened = slug;
        },
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.textContaining('Trilha A'));
    await t.pump(const Duration(milliseconds: 300));
    expect(opened, 'trilha-a');
  });
}
