import 'package:aura/core/l10n/app_language.dart';

/// The study objectives: there is no "Todas". A code this build does not know
/// is null in [fromDb], never an error.
/// [dbValue] is `content_categories.code`.
enum ContentCategory {
  enem('enem'),
  vestibular('vestibular'),
  concurso('concurso'),

  /// National exam for university students; never mixed with [enem].
  enade('enade');

  const ContentCategory(this.dbValue);

  final String dbValue;

  /// Whether it covers the school subjects (essay and current events too).
  bool get isSchool => this == enem || this == vestibular;

  static ContentCategory? fromDb(String? value) =>
      values.where((c) => c.dbValue == value).firstOrNull;

  String label(AppLanguage language) => switch (this) {
    ContentCategory.enem => 'ENEM',
    ContentCategory.vestibular => switch (language) {
      AppLanguage.portuguese => 'Vestibulares',
      AppLanguage.english => 'Entrance exams',
      AppLanguage.spanish => 'Vestibulares',
    },
    ContentCategory.concurso => switch (language) {
      AppLanguage.portuguese => 'Concursos',
      AppLanguage.english => 'Civil service',
      AppLanguage.spanish => 'Concursos',
    },
    ContentCategory.enade => 'ENADE',
  };
}
