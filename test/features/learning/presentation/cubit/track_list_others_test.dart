import 'package:aura/core/error/result.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/presentation/cubit/track_list_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Repo extends Mock implements LearningRepository {}

LearningTrackSummary _t(String id, {String? category}) => LearningTrackSummary(
  id: id,
  slug: id,
  title: id,
  subjects: const ['matematica'],
  stepCount: 3,
  category: category,
);

void main() {
  test(
    'tela geral separa trilhas de outras categorias das da categoria atual',
    () async {
      final repo = _Repo();
      when(
        () => repo.listTracks(subject: any(named: 'subject')),
      ).thenAnswer((_) async => Success([_t('geral')]));
      when(() => repo.listTracks(allCategories: true)).thenAnswer(
        (_) async => Success([_t('geral'), _t('enem-1', category: 'enem')]),
      );
      final cubit = TrackListCubit(repo);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      final s = cubit.state as TrackListLoaded;
      expect(s.tracks.map((t) => t.id), ['geral']);
      expect(s.otherTracks.map((t) => t.id), ['enem-1']);
      await cubit.close();
    },
  );

  test('aba da materia nao busca outras categorias', () async {
    final repo = _Repo();
    when(
      () => repo.listTracks(subject: any(named: 'subject')),
    ).thenAnswer((_) async => Success([_t('a')]));
    final cubit = TrackListCubit(repo, subject: 'matematica');
    await Future<void>.delayed(Duration.zero);
    expect((cubit.state as TrackListLoaded).otherTracks, isEmpty);
    verifyNever(() => repo.listTracks(allCategories: true));
    await cubit.close();
  });
}
