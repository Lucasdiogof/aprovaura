import 'package:equatable/equatable.dart';
import 'package:aura/features/profile/domain/entities/goal.dart';

class OnboardingState extends Equatable {
  const OnboardingState({
    this.step = 0,
    this.goal,
    this.examYear,
    this.saving = false,
  });

  final int step;
  final Goal? goal;
  final String? examYear;
  final bool saving;

  OnboardingState copyWith({
    int? step,
    Goal? goal,
    String? examYear,
    bool? saving,
  }) {
    return OnboardingState(
      step: step ?? this.step,
      goal: goal ?? this.goal,
      examYear: examYear ?? this.examYear,
      saving: saving ?? this.saving,
    );
  }

  @override
  List<Object?> get props => [step, goal, examYear, saving];
}
