import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';
import 'package:aura/features/access/domain/repositories/access_repository.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/flashcards/data/flashcard_runtime.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_repository.dart';
import 'package:aura/features/flashcards/presentation/flashcard_hub_cubit.dart';
import 'package:aura/features/flashcards/presentation/flashcard_hub_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/pump_app.dart';

class _Client extends Mock implements SupabaseClient {}

class _Repo extends Mock implements FlashcardRepository {}

class _Access extends AccessRepository {
  Result<AccessStatus> result = const Success(_trial);
  List<PendingLegal> legal = const [];
  @override
  Future<Result<AccessStatus>> refresh() async => result;
  @override
  Future<AccessContext> loadContext() async => const AccessContext();
  @override
  Future<List<PendingLegal>?> loadPendingLegal() async => legal;
  @override
  Future<void> clear() async {}
}

const _trial = AccessStatus(enforced: true, allowed: true, sources: ['trial']);
const _expired = AccessStatus(enforced: true, allowed: false);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Access server;
  late AccessCubit access;
  late ConnectionMonitor monitor;
  late FlashcardHubCubit hub;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final repo = _Repo();
    when(() => repo.userId).thenReturn('u');
    when(() => repo.locale).thenReturn('pt-BR');
    when(() => repo.accountChanges).thenAnswer((_) => const Stream.empty());
    when(() => repo.localeChanges).thenAnswer((_) => const Stream.empty());
    when(() => repo.overview(category: any(named: 'category'))).thenAnswer(
      (_) async => const Success([
        FlashcardNodeOverview(
          subject: 'fisica',
          nodeId: 'n',
          nodeTitle: 'n',
          studied: 0,
          total: 4,
          due: 0,
          newAvailable: 4,
          learned: 0,
        ),
      ]),
    );
    server = _Access();
    access = AccessCubit(server, version: '1.0.0');
    monitor = ConnectionMonitor(_Client());
    hub = FlashcardHubCubit(
      FlashcardRuntime(
        repo,
        await SharedPreferences.getInstance(),
        access,
        monitor,
        server,
      ),
    );
  });

  tearDown(() async {
    await hub.close();
    await access.close();
    monitor.dispose();
  });

  test(
    'teste de 3 dias abre os flashcards mesmo com termos pendentes',
    () async {
      server.legal = const [PendingLegal(kind: 'terms', version: '2026-12-01')];
      await hub.load();
      await pumpEventQueue();
      expect(hub.state.failure, isNull);
      expect(hub.state.categories, ContentCategory.values);
    },
  );

  test('teste vencido bloqueia e assinar reabre sem tocar em nada', () async {
    server.result = const Success(_expired);
    await hub.load();
    await pumpEventQueue();
    expect(hub.state.failure, isA<PremiumRequiredFailure>());

    server.result = const Success(_trial);
    await access.refresh(force: true);
    await pumpEventQueue();
    expect(hub.state.failure, isNull);
    expect(hub.state.categories, isNotEmpty);
  });

  test('falha técnica com acesso ativo não vira aviso de plano', () async {
    await access.refresh(force: true);
    server.result = Error(ServerFailure());
    await hub.load();
    await pumpEventQueue();
    expect(hub.state.failure, isA<UnexpectedFailure>());
  });

  testWidgets('configurações de estudo abrem num bottom sheet e salvam', (
    t,
  ) async {
    await t.runAsync(() => hub.load());
    await t.pumpApp(
      BlocProvider.value(value: hub, child: const FlashcardHubPage()),
    );
    final before = hub.state.prefs.limit;
    await t.tap(find.byIcon(Icons.tune));
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    await t.tap(find.byIcon(Icons.add_circle_outline));
    await t.pump();
    await t.tap(find.text('Salvar'));
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(hub.state.prefs.limit, before + 5);
  });
}
