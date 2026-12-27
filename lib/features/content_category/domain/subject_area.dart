import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/subjects/domain/entities/server_subject.dart';

/// Agrupamento visual das matérias de um objetivo (filtro da tela Praticar).
/// Só organiza o que já vem do servidor; matéria sem grupo aparece em "Outras".
class SubjectArea {
  const SubjectArea(this.id, this.pt, this.en, this.es, this.subjects);

  final String id;
  final String pt;
  final String en;
  final String es;
  final Set<String> subjects;

  String label(AppLanguage l) => switch (l) {
    AppLanguage.portuguese => pt,
    AppLanguage.english => en,
    AppLanguage.spanish => es,
  };

  static const otherId = 'outras';

  static const _linguagens =
      SubjectArea('linguagens', 'Linguagens', 'Languages', 'Lenguajes', {
        'portugues',
        'literatura',
        'artes',
        'educacao_fisica',
        'ingles',
        'espanhol',
        'redacao',
      });
  static const _natureza = SubjectArea(
    'natureza',
    'Natureza',
    'Natural sciences',
    'Ciencias naturales',
    {'fisica', 'quimica', 'biologia'},
  );
  static const _matematica = SubjectArea(
    'matematica',
    'Matemática',
    'Mathematics',
    'Matemáticas',
    {
      'matematica',
      'estatistica',
      'matematica_financeira',
      'educacao_financeira',
    },
  );

  static const _enem = [
    _linguagens,
    SubjectArea('humanas', 'Humanas', 'Humanities', 'Humanidades', {
      'historia',
      'geografia',
      'filosofia',
      'sociologia',
      'atualidades',
      'direitos_humanos',
      'economia',
      'dir_consumidor',
      'dir_ambiental',
    }),
    _natureza,
    _matematica,
  ];

  static const _vestibular = [
    _linguagens,
    SubjectArea('humanas', 'Humanas', 'Humanities', 'Humanidades', {
      'historia',
      'geografia',
      'filosofia',
      'sociologia',
      'atualidades',
    }),
    _natureza,
    _matematica,
    SubjectArea(
      'sociais_aplicadas',
      'Sociais aplicadas',
      'Applied social sciences',
      'Ciencias sociales aplicadas',
      {'economia', 'politica_comparada', 'marketing', 'psicologia'},
    ),
  ];

  static const _concurso = [
    SubjectArea(
      'portugues_idiomas',
      'Português e idiomas',
      'Portuguese and languages',
      'Portugués e idiomas',
      {'portugues', 'redacao', 'redacao_oficial', 'ingles', 'espanhol'},
    ),
    SubjectArea(
      'matematica_raciocinio',
      'Matemática e raciocínio',
      'Math and reasoning',
      'Matemáticas y razonamiento',
      {
        'matematica',
        'raciocinio_logico',
        'estatistica',
        'matematica_financeira',
      },
    ),
    SubjectArea('direito', 'Direito', 'Law', 'Derecho', {
      'dir_constitucional',
      'dir_administrativo',
      'dir_penal',
      'dir_proc_civil',
      'dir_proc_penal',
      'dir_trabalho',
      'dir_proc_trabalho',
      'dir_tributario',
      'dir_previdenciario',
      'dir_empresarial',
      'dir_civil',
      'dir_consumidor',
      'dir_ambiental',
      'dir_eleitoral',
      'dir_financeiro',
      'dir_militar',
      'dir_internacional_publico',
      'direitos_humanos',
      'criminologia',
      'licitacoes_contratos',
      'legislacao_especifica',
    }),
    SubjectArea(
      'adm_gestao',
      'Administração e gestão',
      'Administration and management',
      'Administración y gestión',
      {
        'adm_publica',
        'adm_geral',
        'adm_materiais',
        'gestao_pessoas',
        'gestao_projetos',
        'gestao_processos_qualidade',
        'governanca_controle',
        'politicas_publicas',
        'logistica',
        'etica_servico_publico',
        'etica_empresarial',
        'arquivologia',
        'marketing',
      },
    ),
    SubjectArea(
      'contabilidade_financas',
      'Contabilidade e finanças',
      'Accounting and finance',
      'Contabilidad y finanzas',
      {
        'contabilidade_geral',
        'contabilidade_custos',
        'contabilidade_publica',
        'afo',
        'auditoria',
        'economia',
        'conhecimentos_bancarios',
        'educacao_financeira',
      },
    ),
    SubjectArea(
      'tecnologia',
      'Tecnologia da informação',
      'Information technology',
      'Tecnologías de la información',
      {
        'informatica',
        'banco_dados',
        'logica_programacao',
        'sistemas_operacionais',
        'redes',
        'engenharia_software',
        'governanca_ti',
        'ciencia_dados_ia',
        'seguranca_informacao',
        'arquitetura_computadores',
        'computacao_nuvem',
      },
    ),
    SubjectArea('educacao', 'Educação', 'Education', 'Educación', {
      'didatica',
      'pedagogia',
      'psicologia_educacao',
      'gestao_escolar',
      'legislacao_educacional',
      'educacao_inclusiva',
      'educacao_fisica',
    }),
    SubjectArea(
      'gerais',
      'Conhecimentos gerais',
      'General knowledge',
      'Conocimientos generales',
      {
        'atualidades',
        'geografia',
        'historia',
        'sociologia',
        'filosofia',
        'politica_comparada',
        'artes',
        'literatura',
        'biologia',
        'quimica',
        'fisica',
      },
    ),
    SubjectArea('saude', 'Saúde', 'Health', 'Salud', {
      'saude_publica_sus',
      'psicologia',
      'medicina',
      'enfermagem',
      'odontologia',
      'fisioterapia',
      'veterinaria',
    }),
    SubjectArea(
      'engenharias',
      'Engenharias e arquitetura',
      'Engineering and architecture',
      'Ingenierías y arquitectura',
      {'arquitetura', 'eng_civil', 'eng_eletrica', 'eng_mecanica'},
    ),
    SubjectArea(
      'agrarias_ambientais',
      'Agrárias e ambientais',
      'Agricultural and environmental',
      'Agrarias y ambientales',
      {},
    ),
    SubjectArea(
      'sociais_aplicadas',
      'Sociais aplicadas',
      'Applied social sciences',
      'Ciencias sociales aplicadas',
      {'servico_social'},
    ),
  ];

  static List<SubjectArea> of(ContentCategory category) => switch (category) {
    ContentCategory.enem => _enem,
    ContentCategory.vestibular => _vestibular,
    ContentCategory.concurso || ContentCategory.enade => _concurso,
  };

  static SubjectArea? byId(ContentCategory category, String? id) =>
      of(category).where((a) => a.id == id).firstOrNull;

  /// A área de [key] em [category]: a que o app já define, senão a que o
  /// servidor publica. Null = "Outras".
  static SubjectArea? areaOf(ContentCategory category, String key) =>
      of(category).where((a) => a.subjects.contains(key)).firstOrNull ??
      byId(category, serverSubject(key)?.area);

  /// Matérias de [keys] que o filtro [id] mostra (null/"outras" tratados fora).
  static List<String> filter(
    ContentCategory category,
    List<String> keys,
    String? id,
  ) {
    if (id == null) return keys;
    final area = byId(category, id);
    if (area == null && id != otherId) return keys;
    return [
      for (final k in keys)
        if (areaOf(category, k) == area) k,
    ];
  }
}
