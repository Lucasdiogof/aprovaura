import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/features/home/presentation/cubit/home_shell_state.dart';

class HomeShellCubit extends Cubit<HomeShellState> {
  HomeShellCubit() : super(const HomeShellState());

  static const homeTab = 0;
  static const trailsTab = 2;
  static const flashcardsTab = 3;

  void navigateToTab(int index) => emit(state.copyWith(index: index));

  /// A Home shortcut to another tab. Completes when the person is back on
  /// Home, like a pushed page would, so the caller can refresh its numbers.
  Future<void> openFromHome(int index) {
    final back = stream.firstWhere(
      (s) => s.index == homeTab,
      orElse: () => state,
    );
    navigateToTab(index);
    return back;
  }
}
