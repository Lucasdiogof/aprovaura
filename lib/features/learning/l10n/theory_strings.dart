import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';

class TheoryStrings {
  const TheoryStrings(this.language);

  final AppLanguage language;

  String _t(String pt, String en, String es) => switch (language) {
    AppLanguage.portuguese => pt,
    AppLanguage.english => en,
    AppLanguage.spanish => es,
  };

  // Lista
  String get listEmptyTitle => _t(
    'Ainda não há teoria neste tópico',
    'No theory for this topic yet',
    'Aún no hay teoría en este tema',
  );
  String get listEmptyBody => _t(
    'Quando houver uma ficha revisada, ela aparece aqui. Você já pode praticar as questões.',
    'When a reviewed sheet is available, it shows up here. You can already practice the questions.',
    'Cuando haya una ficha revisada, aparecerá aquí. Ya puedes practicar las preguntas.',
  );
  String get listError => _t(
    'Não foi possível carregar a teoria.',
    'Could not load the theory.',
    'No se pudo cargar la teoría.',
  );
  String get listErrorOffline => _t(
    'Sem conexão. Conecte-se para carregar a teoria.',
    'You are offline. Connect to load the theory.',
    'Sin conexión. Conéctate para cargar la teoría.',
  );
  String get savedContentNotice => _t(
    'Mostrando conteúdo salvo no aparelho.',
    'Showing content saved on this device.',
    'Mostrando contenido guardado en el dispositivo.',
  );
  String get retry => _t('Tentar novamente', 'Try again', 'Intentar de nuevo');
  String get readLabel => _t('Lida', 'Read', 'Leída');
  String get favoriteLabel => _t('Favorita', 'Favorite', 'Favorita');

  String kindLabel(TheoryKind kind) => switch (kind) {
    TheoryKind.ficha => _t('Ficha', 'Study sheet', 'Ficha'),
    TheoryKind.resumo => _t('Resumo', 'Summary', 'Resumen'),
    TheoryKind.exemploResolvido => _t(
      'Exemplo resolvido',
      'Worked example',
      'Ejemplo resuelto',
    ),
    TheoryKind.errosComuns => _t(
      'Erros comuns',
      'Common mistakes',
      'Errores comunes',
    ),
  };

  String readMinutes(int n) =>
      _t('$n min de leitura', '$n min read', '$n min de lectura');

  // Leitor
  String get loadingSheet =>
      _t('Carregando a ficha', 'Loading the sheet', 'Cargando la ficha');
  String get sheetError => _t(
    'Não foi possível abrir esta ficha.',
    'Could not open this sheet.',
    'No se pudo abrir esta ficha.',
  );
  String get addFavorite =>
      _t('Favoritar ficha', 'Favorite sheet', 'Marcar como favorita');
  String get removeFavorite => _t(
    'Remover dos favoritos',
    'Remove from favorites',
    'Quitar de favoritos',
  );
  String get moreActions => _t('Mais ações', 'More actions', 'Más acciones');
  String get goToReferences =>
      _t('Ir para as referências', 'Go to references', 'Ir a las referencias');
  String get copyText => _t(
    'Copiar texto da ficha',
    'Copy sheet text',
    'Copiar texto de la ficha',
  );
  String get textCopied => _t('Texto copiado', 'Text copied', 'Texto copiado');
  String get markStudied =>
      _t('Marcar como estudada', 'Mark as studied', 'Marcar como estudiada');
  String get studied => _t('Estudada', 'Studied', 'Estudiada');
  String get studiedAnnouncement => _t(
    'Ficha marcada como estudada',
    'Sheet marked as studied',
    'Ficha marcada como estudiada',
  );
  String get favoriteAdded => _t(
    'Ficha adicionada aos favoritos',
    'Sheet added to favorites',
    'Ficha añadida a favoritos',
  );
  String get favoriteRemoved => _t(
    'Ficha removida dos favoritos',
    'Sheet removed from favorites',
    'Ficha quitada de favoritos',
  );
  String get practice => _t(
    'Praticar questões deste tópico',
    'Practice questions on this topic',
    'Practicar preguntas de este tema',
  );
  String get memorize => _t(
    'Memorizar este tópico com flashcards',
    'Memorize this topic with flashcards',
    'Memorizar este tema con tarjetas',
  );
  String get previous => _t('Anterior', 'Previous', 'Anterior');
  String get next => _t('Próxima', 'Next', 'Siguiente');
  String get references => _t('Referências', 'References', 'Referencias');
  String referenceDate(String date) => _t(
    'Conteúdo de referência em $date',
    'Reference content as of $date',
    'Contenido de referencia a $date',
  );
  String get localeFallbackNotice => _t(
    'Esta ficha ainda não está disponível no seu idioma. Mostrando a versão em português.',
    'This sheet is not available in your language yet. Showing the Portuguese version.',
    'Esta ficha aún no está disponible en tu idioma. Mostrando la versión en portugués.',
  );
  String get outdatedNotice => _t(
    'Esta ficha pode estar desatualizada. Confira as referências ao final.',
    'This sheet may be out of date. Check the references at the end.',
    'Esta ficha puede estar desactualizada. Consulta las referencias al final.',
  );
  String progressLabel(int percent) => _t(
    'Progresso de leitura: $percent%',
    'Reading progress: $percent%',
    'Progreso de lectura: $percent%',
  );

  String get premiumRequired => _t(
    'A teoria faz parte do conteúdo de estudo. Verifique seu acesso.',
    'Theory is part of the study content. Check your access.',
    'La teoría es parte del contenido de estudio. Revisa tu acceso.',
  );
  String get actionFailed => _t(
    'Não foi possível salvar. Tente novamente.',
    'Could not save. Try again.',
    'No se pudo guardar. Inténtalo de nuevo.',
  );
  String formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return switch (language) {
      AppLanguage.english => '${two(d.month)}/${two(d.day)}/${d.year}',
      _ => '${two(d.day)}/${two(d.month)}/${d.year}',
    };
  }

  // Markdown
  /// Rótulo do leitor de tela: TeX lido como texto ("x elevado a 2"),
  /// não como código ("x circunflexo 2").
  String formula(String tex) =>
      '${_t('Fórmula', 'Formula', 'Fórmula')}: ${spokenMath(tex)}';

  String spokenMath(String tex) {
    final w = _mathWords;
    String say(String key) => ' ${w[key] ?? key} ';
    var s = tex.replaceAll(
      RegExp(r'\\(left|right|displaystyle|quad|qquad|[,;:!])'),
      ' ',
    );
    final rules = <RegExp, String Function(Match)>{
      RegExp(r'\\[dt]?frac\s*\{([^{}]*)\}\s*\{([^{}]*)\}'): (m) =>
          ' ${m[1]}${say('over')}${m[2]} ',
      RegExp(r'\\sqrt\s*\[([^\]]*)\]\s*\{([^{}]*)\}'): (m) =>
          '${say('root')}${m[1]}${say('of')}${m[2]} ',
      RegExp(r'\\sqrt\s*\{([^{}]*)\}'): (m) => '${say('sqrt')}${m[1]} ',
      RegExp(r'\^\s*\{([^{}]*)\}'): (m) => '${say('^')}${m[1]} ',
      RegExp(r'_\s*\{([^{}]*)\}'): (m) => '${say('_')}${m[1]} ',
      RegExp(
        r'\\(?:mathrm|mathbf|text|textrm|operatorname)\s*\{([^{}]*)\}',
      ): (m) =>
          ' ${m[1]} ',
    };
    // Repete até esvaziar as chaves: resolve frações/raízes aninhadas.
    for (var prev = ''; prev != s;) {
      prev = s;
      for (final r in rules.entries) {
        s = s.replaceAllMapped(r.key, r.value);
      }
    }
    s = s
        .replaceAllMapped(RegExp(r'\^\s*(\S)'), (m) => '${say('^')}${m[1]} ')
        .replaceAllMapped(RegExp(r'_\s*(\S)'), (m) => '${say('_')}${m[1]} ')
        .replaceAllMapped(RegExp(r'\\([a-zA-Z]+)'), (m) => say(m[1]!))
        .replaceAllMapped(RegExp(r'[=+\-<>]'), (m) => say(m[0]!))
        .replaceAll(RegExp(r'[{}]|\s+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return s;
  }

  Map<String, String> get _mathWords => switch (language) {
    AppLanguage.portuguese => const {
      'over': 'sobre',
      'root': 'raiz de índice',
      'of': 'de',
      'sqrt': 'raiz quadrada de',
      '^': 'elevado a',
      '_': 'índice',
      '=': 'igual a',
      '+': 'mais',
      '-': 'menos',
      '<': 'menor que',
      '>': 'maior que',
      'cdot': 'vezes',
      'times': 'vezes',
      'div': 'dividido por',
      'pm': 'mais ou menos',
      'leq': 'menor ou igual a',
      'le': 'menor ou igual a',
      'geq': 'maior ou igual a',
      'ge': 'maior ou igual a',
      'neq': 'diferente de',
      'approx': 'aproximadamente',
      'infty': 'infinito',
      'to': 'tende a',
      'rightarrow': 'implica',
      'sum': 'somatório',
      'int': 'integral',
      'degree': 'graus',
    },
    AppLanguage.english => const {
      'over': 'over',
      'root': 'root of index',
      'of': 'of',
      'sqrt': 'square root of',
      '^': 'to the power of',
      '_': 'sub',
      '=': 'equals',
      '+': 'plus',
      '-': 'minus',
      '<': 'less than',
      '>': 'greater than',
      'cdot': 'times',
      'times': 'times',
      'div': 'divided by',
      'pm': 'plus or minus',
      'leq': 'less than or equal to',
      'le': 'less than or equal to',
      'geq': 'greater than or equal to',
      'ge': 'greater than or equal to',
      'neq': 'not equal to',
      'approx': 'approximately',
      'infty': 'infinity',
      'to': 'tends to',
      'rightarrow': 'implies',
      'sum': 'sum',
      'int': 'integral',
      'degree': 'degrees',
    },
    AppLanguage.spanish => const {
      'over': 'sobre',
      'root': 'raíz de índice',
      'of': 'de',
      'sqrt': 'raíz cuadrada de',
      '^': 'elevado a',
      '_': 'subíndice',
      '=': 'igual a',
      '+': 'más',
      '-': 'menos',
      '<': 'menor que',
      '>': 'mayor que',
      'cdot': 'por',
      'times': 'por',
      'div': 'dividido por',
      'pm': 'más o menos',
      'leq': 'menor o igual a',
      'le': 'menor o igual a',
      'geq': 'mayor o igual a',
      'ge': 'mayor o igual a',
      'neq': 'distinto de',
      'approx': 'aproximadamente',
      'infty': 'infinito',
      'to': 'tiende a',
      'rightarrow': 'implica',
      'sum': 'sumatoria',
      'int': 'integral',
      'degree': 'grados',
    },
  };
  String imageLabel(String? alt) => (alt == null || alt.trim().isEmpty)
      ? _t('Imagem', 'Image', 'Imagen')
      : alt;
  String get imageUnavailable =>
      _t('Imagem indisponível', 'Image unavailable', 'Imagen no disponible');
  String get openLinkTitle => _t(
    'Abrir link externo?',
    'Open external link?',
    '¿Abrir enlace externo?',
  );
  String openLinkBody(String url) => _t(
    'Você vai sair do app para abrir:\n$url',
    'You will leave the app to open:\n$url',
    'Saldrás de la app para abrir:\n$url',
  );
  String get openLink => _t('Abrir', 'Open', 'Abrir');
  String get cancel => _t('Cancelar', 'Cancel', 'Cancelar');
}
