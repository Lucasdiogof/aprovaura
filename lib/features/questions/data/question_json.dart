import 'package:aura/features/questions/domain/entities/question.dart';
import 'package:aura/features/questions/domain/entities/question_difficulty.dart';

/// One question row, as every question RPC returns it. `subject` and
/// `preserve_option_order` are absent in some of them (and in decks cached by
/// older builds): null and "may be shuffled".
Question questionFromJson(Map<String, dynamic> json) => Question(
  id: json['id'] as String,
  prompt: json['prompt'] as String,
  options: (json['options'] as List<dynamic>).cast<String>(),
  correctIndex: json['correct_index'] as int,
  explanation: json['explanation'] as String?,
  difficulty: QuestionDifficulty.fromDb(json['difficulty'] as String?),
  subject: json['subject'] as String?,
  preserveOptionOrder: json['preserve_option_order'] as bool? ?? false,
);
