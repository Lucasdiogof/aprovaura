import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/learning/l10n/trails_strings.dart';
import 'package:aura/features/learning/presentation/cubit/continue_learning_cubit.dart';
import 'package:aura/features/learning/presentation/cubit/learning_availability_cubit.dart';
import 'package:aura/features/learning/presentation/cubit/learning_error_kind.dart';
import 'package:aura/features/learning/presentation/cubit/theory_list_cubit.dart';
import 'package:aura/features/learning/presentation/cubit/theory_reader_cubit.dart';
import 'package:aura/features/learning/presentation/cubit/track_detail_cubit.dart';
import 'package:aura/features/learning/presentation/cubit/track_list_cubit.dart';

class _Repo extends Mock implements LearningRepository {}

TheorySheetSummary _summary({
  String id = 's1',
  bool read = false,
  bool fav = false,
}) => TheorySheetSummary(
  id: id,
  slug: 'funcoes',
  title: 'Funções',
  kind: TheoryKind.ficha,
  catalogNodeId: 'n1',
  subject: 'matematica',
  readMinutes: 5,
  orderIndex: 1,
  isRead: read,
  isFavorite: fav,
);

TheorySheet _sheet({bool read = false, bool fav = false}) => TheorySheet(
  summary: _summary(read: read, fav: fav),
  bodyMd: '## Oi',
  nodeTitle: 'Funções',
);

TrackStep _step(String id, StepState state, {bool theoryDone = false}) =>
    TrackStep(
      id: id,
      position: 1,
      kind: StepKind.theory,
      title: id,
      state: state,
      nodeIds: const ['n1'],
      theoryDone: theoryDone,
    );

LearningTrackDetail _detail(List<TrackStep> steps, {bool enrolled = false}) =>
    LearningTrackDetail(
      summary: LearningTrackSummary(
        id: 't1',
        slug: 'trilha',
        title: 'Trilha',
        subjects: const ['matematica'],
        stepCount: steps.length,
        enrolled: enrolled,
      ),
      steps: steps,
    );

Future<void> settle() => pumpEventQueue();

void main() {
  late _Repo repo;

  setUp(() {
    repo = _Repo();
    when(
      () => repo.cachedSheets(
        catalogNodeId: any(named: 'catalogNodeId'),
        subject: any(named: 'subject'),
      ),
    ).thenAnswer((_) async => null);
    when(() => repo.cachedSheet(any())).thenAnswer((_) async => null);
  });

  group('TheoryListCubit', () {
    void stubList(Result<List<TheorySheetSummary>> r) => when(
      () => repo.listSheets(
        catalogNodeId: any(named: 'catalogNodeId'),
        subject: any(named: 'subject'),
        kind: any(named: 'kind'),
      ),
    ).thenAnswer((_) async => r);

    test('carrega do servidor', () async {
      stubList(Success([_summary()]));
      final c = TheoryListCubit(repo, catalogNodeId: 'n1');
      await settle();
      expect(c.state, isA<TheoryListLoaded>());
      expect((c.state as TheoryListLoaded).offlineReason, isNull);
      await c.close();
    });

    test('sem rede e com cópia salva: mostra a cópia com motivo', () async {
      when(
        () => repo.cachedSheets(
          catalogNodeId: any(named: 'catalogNodeId'),
          subject: any(named: 'subject'),
        ),
      ).thenAnswer((_) async => [_summary()]);
      stubList(Error(NetworkFailure()));
      final c = TheoryListCubit(repo, catalogNodeId: 'n1');
      await settle();
      final s = c.state as TheoryListLoaded;
      expect(s.sheets, hasLength(1));
      expect(s.offlineReason, LearningErrorKind.connection);
      await c.close();
    });

    test('sem rede e sem cópia: erro de conexão; premium é distinto', () async {
      stubList(Error(RequestTimeoutFailure()));
      var c = TheoryListCubit(repo);
      await settle();
      expect(c.state, const TheoryListError(LearningErrorKind.connection));
      await c.close();

      stubList(Error(PremiumRequiredFailure()));
      c = TheoryListCubit(repo);
      await settle();
      expect(c.state, const TheoryListError(LearningErrorKind.premium));
      await c.close();
    });

    test('refresh em falha mantém a lista que já estava na tela', () async {
      stubList(Success([_summary()]));
      final c = TheoryListCubit(repo);
      await settle();
      stubList(Error(ServerFailure()));
      await c.refresh();
      final s = c.state as TheoryListLoaded;
      expect(s.sheets, hasLength(1));
      expect(s.offlineReason, LearningErrorKind.server);
      await c.close();
    });
  });

  group('TheoryReaderCubit', () {
    setUp(() {
      when(
        () => repo.getSheet(any()),
      ).thenAnswer((_) async => Success(_sheet()));
      when(
        () => repo.touchSheet(any(), progress: any(named: 'progress')),
      ).thenAnswer((_) async => const Success(null));
    });

    test(
      'abrir registra a ficha para "continuar" sem marcar como lida',
      () async {
        final c = TheoryReaderCubit(repo, slug: 'a');
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        verify(() => repo.touchSheet('s1')).called(1);
        c.updateReadProgress(0.5);
        verify(() => repo.touchSheet('s1', progress: 0.5)).called(1);
        verifyNever(() => repo.markSheetRead(any()));
        await c.close();
      },
    );

    TheorySheetSummary current(TheoryReaderCubit c) =>
        (c.state as TheoryReaderLoaded).sheet.summary;

    test(
      'carrega e expõe requestedLocaleServed=false para a UI avisar',
      () async {
        when(() => repo.getSheet(any())).thenAnswer(
          (_) async => Success(
            TheorySheet(
              summary: _summary(),
              bodyMd: 'x',
              nodeTitle: 'n',
              requestedLocaleServed: false,
            ),
          ),
        );
        final c = TheoryReaderCubit(repo, slug: 'funcoes');
        await settle();
        expect(
          (c.state as TheoryReaderLoaded).sheet.requestedLocaleServed,
          isFalse,
        );
        await c.close();
      },
    );

    test('erro de rede usa a ficha salva; sem ela, vira erro', () async {
      when(
        () => repo.getSheet(any()),
      ).thenAnswer((_) async => Error(NetworkFailure()));
      var c = TheoryReaderCubit(repo, slug: 'funcoes');
      await settle();
      expect(c.state, const TheoryReaderError(LearningErrorKind.connection));
      await c.close();

      when(() => repo.cachedSheet(any())).thenAnswer((_) async => _sheet());
      c = TheoryReaderCubit(repo, slug: 'funcoes');
      await settle();
      expect(
        (c.state as TheoryReaderLoaded).offlineReason,
        LearningErrorKind.connection,
      );
      await c.close();
    });

    test('favoritar: otimista e confirmado', () async {
      final gate = Completer<Result<void>>();
      when(
        () => repo.setSheetFavorite(any(), value: any(named: 'value')),
      ).thenAnswer((_) => gate.future);
      final c = TheoryReaderCubit(repo, slug: 'funcoes');
      await settle();
      final f = c.toggleFavorite();
      expect(current(c).isFavorite, isTrue, reason: 'antes da resposta');
      gate.complete(const Success(null));
      await f;
      expect(current(c).isFavorite, isTrue);
      expect((c.state as TheoryReaderLoaded).actionError, isNull);
      verify(() => repo.setSheetFavorite('s1', value: true)).called(1);
      await c.close();
    });

    test('favoritar com falha faz rollback e sinaliza o erro', () async {
      when(
        () => repo.setSheetFavorite(any(), value: any(named: 'value')),
      ).thenAnswer((_) async => Error(NetworkFailure()));
      final c = TheoryReaderCubit(repo, slug: 'funcoes');
      await settle();
      await c.toggleFavorite();
      expect(current(c).isFavorite, isFalse);
      expect(
        (c.state as TheoryReaderLoaded).actionError,
        LearningErrorKind.connection,
      );
      await c.close();
    });

    test('desfavoritar envia value=false', () async {
      when(
        () => repo.getSheet(any()),
      ).thenAnswer((_) async => Success(_sheet(fav: true)));
      when(
        () => repo.setSheetFavorite(any(), value: any(named: 'value')),
      ).thenAnswer((_) async => const Success(null));
      final c = TheoryReaderCubit(repo, slug: 'funcoes');
      await settle();
      await c.toggleFavorite();
      expect(current(c).isFavorite, isFalse);
      verify(() => repo.setSheetFavorite('s1', value: false)).called(1);
      await c.close();
    });

    test('marcar lida: otimista, uma só chamada, rollback em falha', () async {
      when(
        () => repo.markSheetRead(any()),
      ).thenAnswer((_) async => Error(ServerFailure()));
      final c = TheoryReaderCubit(repo, slug: 'funcoes');
      await settle();
      await c.markRead();
      expect(current(c).isRead, isFalse);
      expect(
        (c.state as TheoryReaderLoaded).actionError,
        LearningErrorKind.server,
      );

      when(
        () => repo.markSheetRead(any()),
      ).thenAnswer((_) async => const Success(null));
      await c.markRead();
      await c.markRead();
      expect(current(c).isRead, isTrue);
      verify(() => repo.markSheetRead('s1')).called(2); // 1 falha + 1 sucesso
      await c.close();
    });

    test(
      'progresso de leitura guarda o máximo e nunca marca lida sozinho',
      () async {
        when(
          () => repo.markSheetRead(any()),
        ).thenAnswer((_) async => const Success(null));
        final c = TheoryReaderCubit(repo, slug: 'funcoes');
        await settle();
        c.updateReadProgress(0.3);
        expect((c.state as TheoryReaderLoaded).readProgress, 0.3);
        c.updateReadProgress(0.1);
        expect((c.state as TheoryReaderLoaded).readProgress, 0.3);
        expect(current(c).isRead, isFalse);
        c.updateReadProgress(0.95);
        await settle();
        expect((c.state as TheoryReaderLoaded).readProgress, 0.95);
        expect(current(c).isRead, isFalse);
        verifyNever(() => repo.markSheetRead(any()));
        await c.close();
      },
    );
  });

  group('TrackListCubit', () {
    test(
      'carrega; erro sem dados vira Error; refresh com falha mantém',
      () async {
        when(() => repo.listTracks(subject: any(named: 'subject'))).thenAnswer(
          (_) async => const Success(<LearningTrackSummary>[
            LearningTrackSummary(
              id: 't1',
              slug: 'a',
              title: 'A',
              subjects: [],
              stepCount: 3,
            ),
          ]),
        );
        final c = TrackListCubit(repo, subject: 'matematica');
        await settle();
        expect((c.state as TrackListLoaded).tracks, hasLength(1));
        when(
          () => repo.listTracks(subject: any(named: 'subject')),
        ).thenAnswer((_) async => Error(NetworkFailure()));
        await c.refresh();
        expect(
          (c.state as TrackListLoaded).offlineReason,
          LearningErrorKind.connection,
        );
        await c.close();

        final c2 = TrackListCubit(repo);
        await settle();
        expect(c2.state, const TrackListError(LearningErrorKind.connection));
        await c2.close();
      },
    );
  });

  group('TrackDetailCubit', () {
    test('iniciar chama startTrack e recarrega', () async {
      var enrolled = false;
      when(() => repo.getTrack(any())).thenAnswer(
        (_) async => Success(
          _detail([_step('st1', StepState.notStarted)], enrolled: enrolled),
        ),
      );
      when(() => repo.startTrack(any())).thenAnswer((_) async {
        enrolled = true;
        return const Success(null);
      });
      final c = TrackDetailCubit(repo, slug: 'trilha');
      await settle();
      expect((c.state as TrackDetailLoaded).detail.summary.enrolled, isFalse);
      await c.start();
      final s = c.state as TrackDetailLoaded;
      expect(s.detail.summary.enrolled, isTrue);
      expect(s.busy, isFalse);
      verify(() => repo.startTrack('t1')).called(1);
      verify(() => repo.getTrack('trilha')).called(2);
      await c.close();
    });

    test('iniciar com falha mantém o detalhe e sinaliza o erro', () async {
      when(() => repo.getTrack(any())).thenAnswer(
        (_) async => Success(_detail([_step('st1', StepState.notStarted)])),
      );
      when(
        () => repo.startTrack(any()),
      ).thenAnswer((_) async => Error(ServerFailure()));
      final c = TrackDetailCubit(repo, slug: 'trilha');
      await settle();
      await c.start();
      final s = c.state as TrackDetailLoaded;
      expect(s.actionError, LearningErrorKind.server);
      expect(s.busy, isFalse);
      await c.close();
    });

    test('registrar progresso aplica a etapa devolvida e recarrega', () async {
      var reloads = 0;
      when(() => repo.getTrack(any())).thenAnswer((_) async {
        reloads++;
        return Success(
          _detail([
            _step(
              'st1',
              reloads > 1 ? StepState.completed : StepState.inProgress,
            ),
            _step('st2', reloads > 1 ? StepState.inProgress : StepState.locked),
          ]),
        );
      });
      when(
        () => repo.recordStepProgress('st1', event: 'theory_done'),
      ).thenAnswer(
        (_) async =>
            Success(_step('st1', StepState.completed, theoryDone: true)),
      );
      final c = TrackDetailCubit(repo, slug: 'trilha');
      await settle();
      await c.recordProgress('st1', 'theory_done');
      final steps = (c.state as TrackDetailLoaded).detail.steps;
      expect(steps[0].state, StepState.completed);
      expect(steps[1].state, StepState.inProgress);
      expect(reloads, 2);
      await c.close();
    });

    test('servidor recusa o progresso: etapa intacta e erro exposto', () async {
      when(() => repo.getTrack(any())).thenAnswer(
        (_) async => Success(_detail([_step('st1', StepState.inProgress)])),
      );
      when(
        () => repo.recordStepProgress(any(), event: any(named: 'event')),
      ).thenAnswer((_) async => Error(ServerFailure()));
      final c = TrackDetailCubit(repo, slug: 'trilha');
      await settle();
      await c.recordProgress('st1', 'practice_done');
      final s = c.state as TrackDetailLoaded;
      expect(s.detail.steps.single.state, StepState.inProgress);
      expect(s.actionError, LearningErrorKind.server);
      verify(() => repo.getTrack('trilha')).called(1);
      await c.close();
    });

    test(
      'recusa de regra (PT422): ruleError com detalhes, sem recarga',
      () async {
        when(() => repo.getTrack(any())).thenAnswer(
          (_) async => Success(_detail([_step('st1', StepState.inProgress)])),
        );
        final refusal = LearningRuleFailure(
          'practice_not_reached',
          details: 'answered=3;required=10;target=10;available=12',
        );
        when(
          () => repo.recordStepProgress(any(), event: any(named: 'event')),
        ).thenAnswer((_) async => Error(refusal));
        final c = TrackDetailCubit(repo, slug: 'trilha');
        await settle();
        await c.recordProgress('st1', 'practice_done');
        final s = c.state as TrackDetailLoaded;
        expect(s.ruleError, refusal);
        expect(s.actionError, isNull);
        expect(s.offlineReason, isNull);
        expect(s.detail.steps.single.state, StepState.inProgress);
        verify(() => repo.getTrack('trilha')).called(1);
        await c.close();
      },
    );

    test('falha na carga: erro; falha na recarga mantém dados', () async {
      when(
        () => repo.getTrack(any()),
      ).thenAnswer((_) async => Error(NetworkFailure()));
      var c = TrackDetailCubit(repo, slug: 'trilha');
      await settle();
      expect(c.state, const TrackDetailError(LearningErrorKind.connection));
      await c.close();

      when(() => repo.getTrack(any())).thenAnswer(
        (_) async => Success(_detail([_step('st1', StepState.inProgress)])),
      );
      c = TrackDetailCubit(repo, slug: 'trilha');
      await settle();
      when(
        () => repo.getTrack(any()),
      ).thenAnswer((_) async => Error(NetworkFailure()));
      await c.refresh();
      expect(
        (c.state as TrackDetailLoaded).offlineReason,
        LearningErrorKind.connection,
      );
      await c.close();
    });
  });

  group('ContinueLearningCubit', () {
    test('null, dados e falha que não apaga o que já está na tela', () async {
      when(
        () => repo.continueLearning(),
      ).thenAnswer((_) async => const Success(null));
      final c = ContinueLearningCubit(repo);
      await settle();
      expect((c.state as ContinueLearningLoaded).data, isNull);

      when(() => repo.continueLearning()).thenAnswer(
        (_) async => const Success(
          ContinueLearning(
            trackSlug: 'a',
            trackTitle: 'A',
            stepTitle: 'E1',
            completedSteps: 1,
            stepCount: 4,
          ),
        ),
      );
      await c.refresh();
      expect((c.state as ContinueLearningLoaded).data!.trackSlug, 'a');

      when(
        () => repo.continueLearning(),
      ).thenAnswer((_) async => Error(NetworkFailure()));
      await c.refresh();
      expect((c.state as ContinueLearningLoaded).data!.trackSlug, 'a');
      await c.close();
    });

    test('falha sem dados anteriores vira Error', () async {
      when(
        () => repo.continueLearning(),
      ).thenAnswer((_) async => Error(PremiumRequiredFailure()));
      final c = ContinueLearningCubit(repo);
      await settle();
      expect(c.state, const ContinueLearningError(LearningErrorKind.premium));
      await c.close();
    });
  });

  group('LearningAvailabilityCubit', () {
    const geo = LearningAvailability(
      theorySubjects: ['matematica'],
      trackSubjects: ['biologia'],
      hasTheory: true,
      hasTracks: true,
    );
    var clock = DateTime(2026);
    setUp(() {
      clock = DateTime(2026);
      LearningAvailabilityStore.now = () => clock;
    });
    tearDown(() => LearningAvailabilityStore.now = DateTime.now);

    test('sem cópia começa null; sucesso expõe; falha mantém o que '
        'já estava na tela', () async {
      when(
        () => repo.availability(),
      ).thenAnswer((_) async => const Success(geo));
      final c = LearningAvailabilityCubit(repo);
      expect(c.state, isNull);
      await settle();
      expect(c.state, geo);

      when(
        () => repo.availability(),
      ).thenAnswer((_) async => Error(NetworkFailure()));
      clock = clock.add(LearningAvailabilityStore.minInterval);
      await c.load();
      expect(c.state, geo);
      await c.close();
    });

    test('falha sem nada conhecido esconde tudo', () async {
      when(
        () => repo.availability(),
      ).thenAnswer((_) async => Error(NetworkFailure()));
      final c = LearningAvailabilityCubit(repo);
      await settle();
      expect(c.state, LearningAvailability.none);
      await c.close();
    });

    test('cópia salva já é o estado inicial (síncrono)', () async {
      when(() => repo.cachedAvailability()).thenReturn(geo);
      final pending = Completer<Result<LearningAvailability>>();
      when(() => repo.availability()).thenAnswer((_) => pending.future);
      final c = LearningAvailabilityCubit(repo);
      expect(c.state, geo);
      pending.complete(const Success(LearningAvailability.none));
      await settle();
      expect(c.state, LearningAvailability.none);
      await c.close();
    });

    test('demora além do limite: some (none) e não segura a tela', () async {
      final pending = Completer<Result<LearningAvailability>>();
      when(() => repo.availability()).thenAnswer((_) => pending.future);
      final c = LearningAvailabilityCubit(
        repo,
        waitLimit: const Duration(milliseconds: 20),
      );
      expect(c.state, isNull);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(c.state, LearningAvailability.none);
      pending.complete(const Success(geo));
      await settle();
      expect(c.state, geo);
      await c.close();
    });

    test('várias telas ao mesmo tempo: uma só consulta', () async {
      final pending = Completer<Result<LearningAvailability>>();
      when(() => repo.availability()).thenAnswer((_) => pending.future);
      final cubits = [
        for (var i = 0; i < 3; i++) LearningAvailabilityCubit(repo),
      ];
      final store = LearningAvailabilityStore.of(repo);
      final extra = store.fetch();
      pending.complete(const Success(geo));
      await settle();
      expect(await extra, isA<Success<LearningAvailability>>());
      for (final c in cubits) {
        expect(c.state, geo);
        await c.close();
      }
      verify(() => repo.availability()).called(1);
    });

    test('voltar à tela revalida no máximo 1x por intervalo', () async {
      when(
        () => repo.availability(),
      ).thenAnswer((_) async => const Success(geo));
      final c = LearningAvailabilityCubit(repo);
      await settle();
      for (var i = 0; i < 5; i++) {
        clock = clock.add(const Duration(seconds: 5));
        await c.load();
      }
      verify(() => repo.availability()).called(1);
      clock = clock.add(LearningAvailabilityStore.minInterval);
      await c.load();
      verify(() => repo.availability()).called(1);
      await c.close();
    });

    test(
      'trocar de conta/objetivo (ou sair) não reaproveita a resposta',
      () async {
        var scope = 'u1|enem';
        when(() => repo.availabilityScope()).thenAnswer((_) => scope);
        when(
          () => repo.availability(),
        ).thenAnswer((_) async => const Success(geo));
        final store = LearningAvailabilityStore.of(repo);
        await store.fetch();
        expect(store.peek(), geo);
        scope = 'u2|enem';
        expect(store.peek(), isNull);
        when(
          () => repo.availability(),
        ).thenAnswer((_) async => const Success(LearningAvailability.none));
        await store.fetch();
        expect(store.peek(), LearningAvailability.none);
        scope = '-|enem';
        expect(store.peek(), isNull);
        scope = 'u1|concursos';
        expect(store.peek(), isNull);
        scope = 'u1|enem';
        expect(store.peek(), geo);
        verify(() => repo.availability()).called(2);
      },
    );
  });

  group('mensagens de recusa do servidor', () {
    const pt = TrailsStrings(AppLanguage.portuguese);
    const en = TrailsStrings(AppLanguage.english);
    const es = TrailsStrings(AppLanguage.spanish);

    test('step_locked usa as posições faltantes', () {
      final f = LearningRuleFailure(
        'step_locked',
        details: 'missing_positions=1,2',
      );
      expect(pt.ruleError(f), 'Conclua antes as etapas 1, 2.');
      expect(en.ruleError(f), 'Complete steps 1, 2 first.');
      expect(es.ruleError(f), 'Completa antes las etapas 1, 2.');
      expect(
        pt.ruleError(LearningRuleFailure('step_locked')),
        'Conclua a etapa anterior antes desta.',
      );
    });

    test('practice_not_reached calcula quantas faltam', () {
      final f = LearningRuleFailure(
        'practice_not_reached',
        details: 'answered=3;required=10;target=10;available=12',
      );
      expect(pt.ruleError(f), 'Faltam 7 questões para cumprir a meta.');
      expect(en.ruleError(f), '7 more questions to reach the goal.');
      expect(es.ruleError(f), 'Faltan 7 preguntas para cumplir la meta.');
    });

    test('theory_not_read, indisponível e desconhecido', () {
      expect(
        pt.ruleError(
          LearningRuleFailure('theory_not_read', details: 'read=1;required=2'),
        ),
        'Leia a teoria antes de marcar como estudada (lidas: 1 de 2).',
      );
      expect(
        pt.ruleError(LearningRuleFailure('step_unavailable')),
        pt.contentUnavailable,
      );
      expect(
        pt.ruleError(
          LearningRuleFailure(
            'invalid_event',
            details: 'event=bogus;allowed=theory_done,practice_done',
          ),
        ),
        pt.actionFailed,
      );
    });
  });
}
