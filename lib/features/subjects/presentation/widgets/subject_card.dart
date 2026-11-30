import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/features/subjects/presentation/widgets/subject_tile.dart';

class SubjectCard extends StatelessWidget {
  const SubjectCard({
    required this.subject,
    required this.language,
    required this.onTap,
    super.key,
    this.inFocus = false,
    this.justEnteredFocus = false,
    this.glow = false,
    this.caption,
  });

  final SubjectLike subject;
  final AppLanguage language;
  final VoidCallback onTap;
  final bool inFocus;
  final bool justEnteredFocus;
  final bool glow;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return SubjectTile(
      icon: subject.icon,
      accentColor: subject.accentColor,
      label: subject.label(language),
      description: subject.description(language),
      inFocus: inFocus,
      justEnteredFocus: justEnteredFocus,
      glow: glow,
      caption: caption,
      onTap: onTap,
    );
  }
}
