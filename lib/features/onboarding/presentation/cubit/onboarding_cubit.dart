import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/onboarding/presentation/cubit/onboarding_state.dart';
import 'package:aura/features/profile/domain/entities/goal.dart';
import 'package:aura/features/profile/domain/repositories/profile_repository.dart';

class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit(this._repository) : super(const OnboardingState());

  final ProfileRepository _repository;

  void selectGoal(Goal goal) => emit(state.copyWith(goal: goal));

  void selectExamYear(String year) => emit(state.copyWith(examYear: year));

  // Steps: 0 goal, 1 exam year (contaPropria finishes right after step 0).
  void next() => emit(state.copyWith(step: state.step + 1));

  void back() => emit(state.copyWith(step: state.step - 1));

  Future<Result<void>> submit() async {
    emit(state.copyWith(saving: true));
    final result = await _repository.updateProfile(
      goal: state.goal,
      examYear: state.examYear,
    );
    emit(state.copyWith(saving: false));
    return result;
  }
}
