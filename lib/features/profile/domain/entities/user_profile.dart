import 'package:equatable/equatable.dart';
import 'package:aura/features/profile/domain/entities/goal.dart';

class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    this.name = '',
    this.username,
    this.avatarUrl,
    this.goal,
    this.examYear,
  });

  final String id;
  final String name;
  final String? username;
  final String? avatarUrl;
  final Goal? goal;
  final String? examYear;

  UserProfile copyWith({
    String? name,
    String? username,
    String? avatarUrl,
    Goal? goal,
    String? examYear,
  }) {
    return UserProfile(
      id: id,
      name: name ?? this.name,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      goal: goal ?? this.goal,
      examYear: examYear ?? this.examYear,
    );
  }

  @override
  List<Object?> get props => [id, name, username, avatarUrl, goal, examYear];
}
