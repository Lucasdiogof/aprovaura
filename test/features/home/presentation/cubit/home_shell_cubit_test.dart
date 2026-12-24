import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aura/features/home/presentation/cubit/home_shell_cubit.dart';
import 'package:aura/features/home/presentation/cubit/home_shell_state.dart';

void main() {
  group(HomeShellCubit, () {
    test('starts with the default $HomeShellState (index 0)', () {
      expect(HomeShellCubit().state, const HomeShellState());
    });

    blocTest<HomeShellCubit, HomeShellState>(
      'navigateToTab emits a state with the given index',
      build: HomeShellCubit.new,
      act: (cubit) => cubit.navigateToTab(2),
      expect: () => [const HomeShellState(index: 2)],
    );

    test('openFromHome switches tab and completes back on Home', () async {
      final cubit = HomeShellCubit();
      var back = false;
      final opened = cubit
          .openFromHome(HomeShellCubit.flashcardsTab)
          .then((_) => back = true);

      expect(cubit.state.index, HomeShellCubit.flashcardsTab);
      cubit.navigateToTab(HomeShellCubit.trailsTab);
      await pumpEventQueue();
      expect(back, isFalse);

      cubit.navigateToTab(HomeShellCubit.homeTab);
      await opened;
      expect(back, isTrue);
      await cubit.close();
    });

    blocTest<HomeShellCubit, HomeShellState>(
      'navigateToTab called repeatedly emits one state per call',
      build: HomeShellCubit.new,
      act: (cubit) {
        cubit.navigateToTab(1);
        cubit.navigateToTab(3);
        cubit.navigateToTab(0);
      },
      expect: () => [
        const HomeShellState(index: 1),
        const HomeShellState(index: 3),
        const HomeShellState(),
      ],
    );
  });
}
