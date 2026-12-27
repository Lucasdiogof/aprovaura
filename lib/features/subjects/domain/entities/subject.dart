import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/utils/fold_text.dart';
import 'package:aura/features/subjects/domain/entities/server_subject.dart';
import 'package:aura/features/subjects/domain/entities/subject_icons.dart';
import 'package:aura/features/subjects/domain/entities/subject_names.dart';

/// What every screen needs from a subject. [Subject] is the fixed set the app
/// ships with; [DynamicSubject] covers keys that only exist in the database
/// (the catalog grows without an app release).
abstract class SubjectLike {
  String get key;
  IconData get icon;
  Color get accentColor;
  String label(AppLanguage language);
  String description(AppLanguage language);
}

/// A subject outside the enum: described by the server, else by the metadata
/// shipped with the app, else derived from the key so it still renders.
class DynamicSubject implements SubjectLike {
  const DynamicSubject(this.key);

  @override
  final String key;

  static const _palette = [
    Color(0xFF4C7CD1),
    Color(0xFF2DBE91),
    Color(0xFFE8A23D),
    Color(0xFFB5577E),
    Color(0xFF7C6FE0),
    Color(0xFF3FA7B5),
    Color(0xFFC77B4A),
    Color(0xFF6B7B8C),
  ];

  SubjectMeta? get _meta => catalogSubjectMeta[key];

  @override
  IconData get icon {
    final server = serverSubject(key);
    return subjectIcon(server?.icon) ??
        _meta?.icon ??
        areaIcon(server?.area) ??
        Icons.bookmark_outline_rounded;
  }

  // Sum of code units, not hashCode: stable across runs and SDK versions.
  @override
  Color get accentColor =>
      _parseColor(serverSubject(key)?.color) ??
      _meta?.color ??
      _palette[key.codeUnits.fold<int>(0, (a, b) => a + b) % _palette.length];

  /// '#4C7CD1' -> opaque color; null for anything else.
  static Color? _parseColor(String? hex) {
    final match = RegExp(
      r'^(?:#|0x[fF]{2})([0-9a-fA-F]{6})$',
    ).firstMatch(hex ?? '');
    if (match == null) return null;
    return Color(0xFF000000 | int.parse(match[1]!, radix: 16));
  }

  /// 'direito_constitucional' -> 'Direito constitucional'.
  @override
  String label(AppLanguage language) {
    final name =
        serverSubjects[language]?[key]?.name ??
        _meta?.name(language) ??
        serverSubject(key)?.name;
    if (name != null) return name;
    final words = key.replaceAll('_', ' ').trim();
    return words.isEmpty ? key : words[0].toUpperCase() + words.substring(1);
  }

  @override
  String description(AppLanguage language) =>
      serverSubjects[language]?[key]?.description ??
      _meta?.description(language) ??
      switch (language) {
        AppLanguage.portuguese => 'Questões e tópicos desta matéria.',
        AppLanguage.english => 'Questions and topics for this subject.',
        AppLanguage.spanish => 'Preguntas y temas de esta materia.',
      };

  @override
  bool operator ==(Object other) => other is DynamicSubject && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// The built-in [Subject] for [key], else a [DynamicSubject].
SubjectLike subjectFromKey(String key) =>
    Subject.fromKey(key) ?? DynamicSubject(key);

/// Every subject this build can describe, in the app's usual order.
List<String> knownSubjectKeys(AppLanguage language) => sortedSubjectKeys([
  for (final s in Subject.values) s.key,
  ...catalogSubjectMeta.keys,
  for (final m in serverSubjects.values) ...m.keys,
], language);

/// The app's usual order for a set of keys, each once: the built-in subjects
/// first (enum order), then the others by name.
List<String> sortedSubjectKeys(Iterable<String> keys, AppLanguage language) {
  final all = keys.toSet();
  final others = [
    for (final k in all)
      if (Subject.fromKey(k) == null)
        (k, foldText(DynamicSubject(k).label(language))),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  return [
    for (final s in Subject.values)
      if (all.contains(s.key)) s.key,
    for (final o in others) o.$1,
  ];
}

enum Subject implements SubjectLike {
  matematica,
  geografia,
  historia,
  portugues,
  biologia,
  fisica,
  quimica,
  filosofia,
  sociologia,
  literatura,
  ingles,
  espanhol,
  artes,
  educacaoFisica,
  atualidades,

  /// Not a question bank: the essay feature (themes, writing, AI marking).
  /// It is a subject so it is ordered with the
  /// others; the Practice grid opens the essay screen for it, and the mock
  /// exam leaves it out.
  redacao;

  /// Has catalog_nodes and questions (everything but Redação).
  /// How this subject is written everywhere outside Dart: the
  /// `catalog_nodes.subject` column, the RPCs, `interested_subjects`.
  ///
  /// It matched `name` while every subject was a single word. Educação
  /// Física broke that — the database says `educacao_fisica`, Dart says
  /// `educacaoFisica` — so the key is spelled out here instead of being
  /// inferred, and callers ask for [key], never for `name`.
  @override
  String get key => switch (this) {
    Subject.educacaoFisica => 'educacao_fisica',
    _ => name,
  };

  /// The subject a stored key refers to, or null for one this version
  /// does not know (a row written by a newer build).
  static Subject? fromKey(String key) =>
      Subject.values.where((subject) => subject.key == key).firstOrNull;

  bool get hasQuestions => this != Subject.redacao;

  @override
  IconData get icon => switch (this) {
    Subject.matematica => Icons.calculate_outlined,
    Subject.geografia => Icons.travel_explore_outlined,
    Subject.historia => Icons.account_balance_outlined,
    Subject.portugues => Icons.menu_book_outlined,
    Subject.biologia => Icons.eco_outlined,
    Subject.fisica => Icons.bolt_outlined,
    Subject.quimica => Icons.science_outlined,
    Subject.filosofia => Icons.psychology_outlined,
    Subject.sociologia => Icons.groups_outlined,
    Subject.literatura => Icons.auto_stories_outlined,
    Subject.ingles => Icons.translate_outlined,
    Subject.espanhol => Icons.language_outlined,
    Subject.artes => Icons.palette_outlined,
    Subject.educacaoFisica => Icons.sports_soccer_outlined,
    Subject.atualidades => Icons.newspaper_outlined,
    Subject.redacao => Icons.edit_note_rounded,
  };

  @override
  Color get accentColor => switch (this) {
    Subject.matematica => const Color(0xFFB5862A),
    Subject.geografia => const Color(0xFF8F6EC8),
    Subject.historia => const Color(0xFF76903B),
    Subject.portugues => const Color(0xFFCD627C),
    Subject.biologia => const Color(0xFF379161),
    Subject.fisica => const Color(0xFF6176CA),
    Subject.quimica => const Color(0xFFA864BA),
    Subject.filosofia => const Color(0xFFAE6B4E),
    Subject.sociologia => const Color(0xFF3A8EA4),
    Subject.literatura => const Color(0xFFB95DAA),
    Subject.ingles => const Color(0xFF4185C8),
    Subject.espanhol => const Color(0xFFCF6458),
    Subject.artes => const Color(0xFF308F87),
    Subject.educacaoFisica => const Color(0xFFCC7235),
    Subject.atualidades => const Color(0xFF728299),
    // The brand violet: Redação is its own thing, not a subject accent.
    Subject.redacao => const Color(0xFF8B5CF6),
  };

  @override
  String label(AppLanguage language) => switch (this) {
    Subject.matematica => switch (language) {
      AppLanguage.portuguese => 'Matemática',
      AppLanguage.english => 'Math',
      AppLanguage.spanish => 'Matemáticas',
    },
    Subject.geografia => switch (language) {
      AppLanguage.portuguese => 'Geografia',
      AppLanguage.english => 'Geography',
      AppLanguage.spanish => 'Geografía',
    },
    Subject.historia => switch (language) {
      AppLanguage.portuguese => 'História',
      AppLanguage.english => 'History',
      AppLanguage.spanish => 'Historia',
    },
    Subject.portugues => switch (language) {
      AppLanguage.portuguese => 'Português',
      AppLanguage.english => 'Portuguese',
      AppLanguage.spanish => 'Portugués',
    },
    Subject.biologia => switch (language) {
      AppLanguage.portuguese => 'Biologia',
      AppLanguage.english => 'Biology',
      AppLanguage.spanish => 'Biología',
    },
    Subject.fisica => switch (language) {
      AppLanguage.portuguese => 'Física',
      AppLanguage.english => 'Physics',
      AppLanguage.spanish => 'Física',
    },
    Subject.quimica => switch (language) {
      AppLanguage.portuguese => 'Química',
      AppLanguage.english => 'Chemistry',
      AppLanguage.spanish => 'Química',
    },
    Subject.filosofia => switch (language) {
      AppLanguage.portuguese => 'Filosofia',
      AppLanguage.english => 'Philosophy',
      AppLanguage.spanish => 'Filosofía',
    },
    Subject.sociologia => switch (language) {
      AppLanguage.portuguese => 'Sociologia',
      AppLanguage.english => 'Sociology',
      AppLanguage.spanish => 'Sociología',
    },
    Subject.literatura => switch (language) {
      AppLanguage.portuguese => 'Literatura',
      AppLanguage.english => 'Literature',
      AppLanguage.spanish => 'Literatura',
    },
    Subject.ingles => switch (language) {
      AppLanguage.portuguese => 'Inglês',
      AppLanguage.english => 'English',
      AppLanguage.spanish => 'Inglés',
    },
    Subject.espanhol => switch (language) {
      AppLanguage.portuguese => 'Espanhol',
      AppLanguage.english => 'Spanish',
      AppLanguage.spanish => 'Español',
    },
    Subject.artes => switch (language) {
      AppLanguage.portuguese => 'Artes',
      AppLanguage.english => 'Arts',
      AppLanguage.spanish => 'Artes',
    },
    Subject.educacaoFisica => switch (language) {
      AppLanguage.portuguese => 'Educação Física',
      AppLanguage.english => 'Physical Education',
      AppLanguage.spanish => 'Educación Física',
    },
    Subject.atualidades => switch (language) {
      AppLanguage.portuguese => 'Atualidades',
      AppLanguage.english => 'Current events',
      AppLanguage.spanish => 'Actualidad',
    },
    Subject.redacao => switch (language) {
      AppLanguage.portuguese => 'Redação',
      AppLanguage.english => 'Essay',
      AppLanguage.spanish => 'Redacción',
    },
  };

  @override
  String description(AppLanguage language) => switch (this) {
    Subject.matematica => switch (language) {
      AppLanguage.portuguese =>
        'Álgebra, funções, geometria, probabilidade e raciocínio quantitativo.',
      AppLanguage.english =>
        'Algebra, functions, geometry, probability and quantitative reasoning.',
      AppLanguage.spanish =>
        'Álgebra, funciones, geometría, probabilidad y razonamiento cuantitativo.',
    },
    Subject.geografia => switch (language) {
      AppLanguage.portuguese =>
        'Geografia física e humana, cartografia, clima, população e geopolítica.',
      AppLanguage.english =>
        'Physical and human geography, cartography, climate, population and geopolitics.',
      AppLanguage.spanish =>
        'Geografía física y humana, cartografía, clima, población y geopolítica.',
    },
    Subject.historia => switch (language) {
      AppLanguage.portuguese =>
        'Da Antiguidade ao Brasil contemporâneo: povos, impérios, revoluções e sociedade.',
      AppLanguage.english =>
        'From antiquity to modern Brazil: peoples, empires, revolutions and society.',
      AppLanguage.spanish =>
        'De la Antigüedad al Brasil contemporáneo: pueblos, imperios, revoluciones y sociedad.',
    },
    Subject.portugues => switch (language) {
      AppLanguage.portuguese =>
        'Gramática, interpretação de texto, tipologia textual e variação linguística.',
      AppLanguage.english =>
        'Grammar, reading comprehension, text types and language variation.',
      AppLanguage.spanish =>
        'Gramática, comprensión de textos, tipología textual y variación lingüística.',
    },
    Subject.biologia => switch (language) {
      AppLanguage.portuguese =>
        'Citologia, genética, evolução, ecologia e fisiologia dos seres vivos.',
      AppLanguage.english =>
        'Cell biology, genetics, evolution, ecology and physiology of living things.',
      AppLanguage.spanish =>
        'Citología, genética, evolución, ecología y fisiología de los seres vivos.',
    },
    Subject.fisica => switch (language) {
      AppLanguage.portuguese =>
        'Mecânica, termologia, óptica, ondas e eletricidade aplicadas a problemas.',
      AppLanguage.english =>
        'Mechanics, thermodynamics, optics, waves and electricity applied to problems.',
      AppLanguage.spanish =>
        'Mecánica, termología, óptica, ondas y electricidad aplicadas a problemas.',
    },
    Subject.quimica => switch (language) {
      AppLanguage.portuguese =>
        'Estequiometria, ligações, reações, soluções, termoquímica e química orgânica.',
      AppLanguage.english =>
        'Stoichiometry, bonding, reactions, solutions, thermochemistry and organic chemistry.',
      AppLanguage.spanish =>
        'Estequiometría, enlaces, reacciones, soluciones, termoquímica y química orgánica.',
    },
    Subject.filosofia => switch (language) {
      AppLanguage.portuguese =>
        'Grandes pensadores, ética, política, teoria do conhecimento e filosofia moderna.',
      AppLanguage.english =>
        'Great thinkers, ethics, politics, epistemology and modern philosophy.',
      AppLanguage.spanish =>
        'Grandes pensadores, ética, política, teoría del conocimiento y filosofía moderna.',
    },
    Subject.sociologia => switch (language) {
      AppLanguage.portuguese =>
        'Clássicos da sociologia, cultura, trabalho, poder e desigualdades sociais.',
      AppLanguage.english =>
        'Sociology classics, culture, work, power and social inequality.',
      AppLanguage.spanish =>
        'Clásicos de la sociología, cultura, trabajo, poder y desigualdades sociales.',
    },
    Subject.literatura => switch (language) {
      AppLanguage.portuguese =>
        'Escolas literárias, autores e obras da literatura brasileira e portuguesa.',
      AppLanguage.english =>
        'Literary movements, authors and works from Brazilian and Portuguese literature.',
      AppLanguage.spanish =>
        'Escuelas literarias, autores y obras de la literatura brasileña y portuguesa.',
    },
    Subject.ingles => switch (language) {
      AppLanguage.portuguese =>
        'Interpretação de textos, gramática e vocabulário em língua inglesa.',
      AppLanguage.english =>
        'Reading comprehension, grammar and vocabulary in English.',
      AppLanguage.spanish =>
        'Comprensión de textos, gramática y vocabulario en inglés.',
    },
    Subject.espanhol => switch (language) {
      AppLanguage.portuguese =>
        'Interpretação de textos, gramática e vocabulário em língua espanhola.',
      AppLanguage.english =>
        'Reading comprehension, grammar and vocabulary in Spanish.',
      AppLanguage.spanish =>
        'Comprensión de textos, gramática y vocabulario en español.',
    },
    Subject.artes => switch (language) {
      AppLanguage.portuguese =>
        'Movimentos artísticos, história da arte, música, teatro e linguagem visual.',
      AppLanguage.english =>
        'Art movements, art history, music, theater and visual language.',
      AppLanguage.spanish =>
        'Movimientos artísticos, historia del arte, música, teatro y lenguaje visual.',
    },
    Subject.educacaoFisica => switch (language) {
      AppLanguage.portuguese =>
        'Esportes, jogos, ginástica, saúde e cultura corporal de movimento.',
      AppLanguage.english =>
        'Sports, games, gymnastics, health and bodily movement culture.',
      AppLanguage.spanish =>
        'Deportes, juegos, gimnasia, salud y cultura corporal de movimiento.',
    },
    Subject.atualidades => switch (language) {
      AppLanguage.portuguese =>
        'Política, economia, meio ambiente e sociedade nos fatos recentes.',
      AppLanguage.english =>
        'Politics, economy, environment and society in recent events.',
      AppLanguage.spanish =>
        'Política, economía, medio ambiente y sociedad en los hechos recientes.',
    },
    Subject.redacao => switch (language) {
      AppLanguage.portuguese =>
        'Escreva sua redação e receba correção por competência.',
      AppLanguage.english =>
        'Write your essay and get it marked by competency.',
      AppLanguage.spanish =>
        'Escribe tu redacción y recibe corrección por competencia.',
    },
  };
}
