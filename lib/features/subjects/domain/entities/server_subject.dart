import 'package:aura/core/l10n/app_language.dart';

/// A subject as the server publishes it (`list_catalog_subjects`). New
/// subjects get their name, icon, color and area from here, without a release.
typedef ServerSubject = ({
  String? area,
  String? icon,
  String? color,
  String name,
  String? description,
});

/// Last known server list per language, by key. Filled from the saved copy at
/// startup and then from the server (ServerSubjectsLoader); empty against a
/// database that does not have it, and everything falls back to the app's own.
final serverSubjects = <AppLanguage, Map<String, ServerSubject>>{};

/// [key] in [language], else in any language that has it.
ServerSubject? serverSubject(String key, [AppLanguage? language]) =>
    serverSubjects[language]?[key] ??
    serverSubjects.values.map((m) => m[key]).nonNulls.firstOrNull;
