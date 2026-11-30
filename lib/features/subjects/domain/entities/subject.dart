import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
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

/// A subject the client has no entry for: icon, color and label are derived
/// from the key so it still renders.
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
  IconData get icon => _meta?.icon ?? Icons.bookmark_outline_rounded;

  // Sum of code units, not hashCode: stable across runs and SDK versions.
  @override
  Color get accentColor =>
      _meta?.color ??
      _palette[key.codeUnits.fold<int>(0, (a, b) => a + b) % _palette.length];

  /// 'direito_constitucional' -> 'Direito constitucional'.
  @override
  String label(AppLanguage language) {
    final meta = _meta;
    if (meta != null) return meta.name(language);
    final words = key.replaceAll('_', ' ').trim();
    return words.isEmpty ? key : words[0].toUpperCase() + words.substring(1);
  }

  @override
  String description(AppLanguage language) => switch (language) {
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
  /// It is a subject so it can be picked as "em foco" and ordered with the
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
    Subject.matematica => const Color(0xFFE8A23D),
    Subject.geografia => const Color(0xFF7C6FE0),
    Subject.historia => const Color(0xFF4CAF83),
    Subject.portugues => const Color(0xFFE0708A),
    Subject.biologia => const Color(0xFF2DBE91),
    Subject.fisica => const Color(0xFF4C7CD1),
    Subject.quimica => const Color(0xFF9C6FE0),
    Subject.filosofia => const Color(0xFFC77B4A),
    Subject.sociologia => const Color(0xFF3FA7B5),
    Subject.literatura => const Color(0xFFB5577E),
    Subject.ingles => const Color(0xFF2E86C1),
    Subject.espanhol => const Color(0xFFD1495B),
    Subject.artes => const Color(0xFF1B998B),
    Subject.educacaoFisica => const Color(0xFFE67E22),
    Subject.atualidades => const Color(0xFF6B7B8C),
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
      AppLanguage.portuguese => 'Exercícios e desafios para todos os níveis.',
      AppLanguage.english => 'Exercises and challenges for every level.',
      AppLanguage.spanish => 'Ejercicios y desafíos para todos los niveles.',
    },
    Subject.geografia => switch (language) {
      AppLanguage.portuguese => 'Explore países, capitais, rios e muito mais.',
      AppLanguage.english => 'Explore countries, capitals, rivers and more.',
      AppLanguage.spanish => 'Explora países, capitales, ríos y mucho más.',
    },
    Subject.historia => switch (language) {
      AppLanguage.portuguese =>
        'Viaje no tempo e aprenda os fatos que marcaram o mundo.',
      AppLanguage.english =>
        'Travel through time and learn the facts that shaped the world.',
      AppLanguage.spanish =>
        'Viaja en el tiempo y aprende los hechos que marcaron el mundo.',
    },
    Subject.portugues => switch (language) {
      AppLanguage.portuguese =>
        'Gramática, interpretação de texto e muito mais.',
      AppLanguage.english => 'Grammar, reading comprehension and more.',
      AppLanguage.spanish => 'Gramática, comprensión de textos y mucho más.',
    },
    Subject.biologia => switch (language) {
      AppLanguage.portuguese => 'Estude os seres vivos e seus processos.',
      AppLanguage.english => 'Study living things and their processes.',
      AppLanguage.spanish => 'Estudia los seres vivos y sus procesos.',
    },
    Subject.fisica => switch (language) {
      AppLanguage.portuguese => 'Entenda as leis da natureza de forma prática.',
      AppLanguage.english => 'Understand the laws of nature in practice.',
      AppLanguage.spanish =>
        'Comprende las leyes de la naturaleza de forma práctica.',
    },
    Subject.quimica => switch (language) {
      AppLanguage.portuguese => 'Reações, elementos e transformações.',
      AppLanguage.english => 'Reactions, elements and transformations.',
      AppLanguage.spanish => 'Reacciones, elementos y transformaciones.',
    },
    Subject.filosofia => switch (language) {
      AppLanguage.portuguese =>
        'Grandes pensadores, ética, política e conhecimento.',
      AppLanguage.english => 'Great thinkers, ethics, politics and knowledge.',
      AppLanguage.spanish =>
        'Grandes pensadores, ética, política y conocimiento.',
    },
    Subject.sociologia => switch (language) {
      AppLanguage.portuguese =>
        'Sociedade, cultura, trabalho, poder e desigualdades.',
      AppLanguage.english => 'Society, culture, work, power and inequality.',
      AppLanguage.spanish =>
        'Sociedad, cultura, trabajo, poder y desigualdades.',
    },
    Subject.literatura => switch (language) {
      AppLanguage.portuguese => 'Escolas literárias, autores e obras.',
      AppLanguage.english => 'Literary movements, authors and works.',
      AppLanguage.spanish => 'Escuelas literarias, autores y obras.',
    },
    Subject.ingles => switch (language) {
      AppLanguage.portuguese => 'Leitura, gramática e vocabulário em inglês.',
      AppLanguage.english => 'Reading, grammar and vocabulary in English.',
      AppLanguage.spanish => 'Lectura, gramática y vocabulario en inglés.',
    },
    Subject.espanhol => switch (language) {
      AppLanguage.portuguese => 'Leitura, gramática e vocabulário em espanhol.',
      AppLanguage.english => 'Reading, grammar and vocabulary in Spanish.',
      AppLanguage.spanish => 'Lectura, gramática y vocabulario en español.',
    },
    Subject.artes => switch (language) {
      AppLanguage.portuguese =>
        'Movimentos artísticos, cultura e linguagem visual.',
      AppLanguage.english => 'Artistic movements, culture and visual language.',
      AppLanguage.spanish =>
        'Movimientos artísticos, cultura y lenguaje visual.',
    },
    Subject.educacaoFisica => switch (language) {
      AppLanguage.portuguese =>
        'Esportes, corpo, saúde e cultura corporal de movimento.',
      AppLanguage.english =>
        'Sports, body, health and bodily movement culture.',
      AppLanguage.spanish =>
        'Deportes, cuerpo, salud y cultura corporal de movimiento.',
    },
    Subject.atualidades => switch (language) {
      AppLanguage.portuguese =>
        'Fique por dentro dos principais acontecimentos.',
      AppLanguage.english => 'Stay on top of major current events.',
      AppLanguage.spanish =>
        'Mantente al día de los principales acontecimientos.',
    },
    Subject.redacao => switch (language) {
      AppLanguage.portuguese => 'Escreva e receba uma correção.',
      AppLanguage.english => 'Write one and get it marked.',
      AppLanguage.spanish => 'Escribe una y recibe una corrección.',
    },
  };
}
