import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';

/// Icon, color and label for a subject key as it comes from the database
/// (catalog_nodes.subject), built-in or not.
({IconData icon, Color color, String label}) subjectStyle(
  String subjectKey,
  AppLanguage language,
) {
  final subject = subjectFromKey(subjectKey);
  return (
    icon: subject.icon,
    color: subject.accentColor,
    label: subject.label(language),
  );
}
