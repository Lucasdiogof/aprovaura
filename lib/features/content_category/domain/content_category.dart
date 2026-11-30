import 'package:aura/core/l10n/app_language.dart';

/// The three study objectives. Exactly three, fixed: there is no "Todas".
/// [dbValue] is `content_categories.code`.
enum ContentCategory {
  enem('enem'),
  vestibular('vestibular'),
  concurso('concurso');

  const ContentCategory(this.dbValue);

  final String dbValue;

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
  };
}
