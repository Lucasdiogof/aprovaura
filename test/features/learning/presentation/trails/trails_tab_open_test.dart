import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/presentation/cubit/content_category_cubit.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/presentation/trails/pages/trails_pages.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
    final categories = await _registerCategories();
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

    // Trocar o objetivo no topo recarrega a lista e vale para o Praticar.
    when(() => repo.listTracks()).thenAnswer(
      (_) async => const Success([
        LearningTrackSummary(
          id: 'b',
          slug: 'trilha-b',
          title: 'Trilha B',
          subjects: ['dir_penal'],
          stepCount: 3,
        ),
        LearningTrackSummary(
          id: 'c',
          slug: 'trilha-c',
          title: 'Trilha C',
          subjects: ['dir_penal', 'portugues'],
          stepCount: 3,
        ),
      ]),
    );
    await t.tap(find.text('Concursos'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(categories.state, ContentCategory.concurso);
    expect(find.textContaining('Trilha A'), findsNothing);
    expect(find.text('Direito'), findsOneWidget);
    expect(find.textContaining('Trilha B'), findsOneWidget);
    expect(find.text('Várias áreas'), findsOneWidget);
    expect(find.textContaining('Trilha C'), findsOneWidget);

    // Objetivo sem trilhas: o seletor continua lá para trocar.
    when(() => repo.listTracks()).thenAnswer((_) async => const Success([]));
    await t.tap(find.text('Vestibulares'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('ENEM'), findsOneWidget);
    expect(find.text('Direito'), findsNothing);
  });
}

Future<ContentCategoryCubit> _registerCategories() async {
  SharedPreferences.setMockInitialValues({});
  final cubit = ContentCategoryCubit(
    await SharedPreferences.getInstance(),
    () => 'u1',
  );
  sl.registerSingleton<ContentCategoryCubit>(cubit);
  addTearDown(() => sl.unregister<ContentCategoryCubit>());
  return cubit;
}
