import 'package:aura/core/l10n/app_language.dart';

/// Prepara texto de questão (Markdown, HTML, LaTeX, símbolos, unidades) para
/// o sintetizador de voz. Só devolve texto novo: nada é gravado de volta.
/// Quando uma expressão não pode ser lida com segurança, o conteúdo é
/// preservado como está em vez de virar uma leitura matematicamente errada.
class SpeechTextNormalizer {
  const SpeechTextNormalizer(this.language);

  final AppLanguage language;

  _W get _w => switch (language) {
    AppLanguage.portuguese => _pt,
    AppLanguage.english => _en,
    AppLanguage.spanish => _es,
  };

  String normalize(String input) {
    var s = input;
    s = _html(s);
    s = _markdown(s);
    s = _latex(s);
    s = _units(s);
    s = _symbols(s);
    s = _abbreviations(s);
    return _lines(s);
  }

  // ---------------------------------------------------------------- HTML --

  String _html(String s) {
    s = s.replaceAll(
      RegExp(r'<br\s*/?>|</p>|</div>|</li>', caseSensitive: false),
      '\n',
    );
    s = s.replaceAllMapped(
      RegExp(r'<sup>(.*?)</sup>', caseSensitive: false),
      (m) => '^{${m[1]}}',
    );
    s = s.replaceAllMapped(
      RegExp(r'<sub>(.*?)</sub>', caseSensitive: false),
      (m) => _subscript(m[1]!),
    );
    s = s.replaceAll(RegExp(r'<[^>]+>'), '');
    return s
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&');
  }

  // Índice inferior (H2O): dígitos soltos para o sintetizador não ler "h dois o"
  // como uma palavra.
  String _subscript(String d) => ' ${d.split('').join(' ')} ';

  // ------------------------------------------------------------ Markdown --

  String _markdown(String s) {
    s = s.replaceAllMapped(
      RegExp(r'!\[([^\]]*)\]\([^)]*\)'),
      (m) => m[1]!.trim(), // sem texto alternativo: nada é inventado
    );
    s = s.replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]*\)'), (m) => m[1]!);
    s = s.replaceAll(RegExp(r'^\s{0,3}#{1,6}\s*', multiLine: true), '');
    s = s.replaceAll(RegExp(r'^\s*(?:[-*+]|\d+[.)])\s+', multiLine: true), '');
    s = s.replaceAll(RegExp(r'^\s*>\s?', multiLine: true), '');
    s = s.replaceAll(RegExp(r'```[a-z]*'), '');
    s = s.replaceAll('`', '');
    s = s.replaceAllMapped(
      RegExp(r'(\*\*|__)(.+?)\1', dotAll: true),
      (m) => m[2]!,
    );
    s = s.replaceAllMapped(
      RegExp(r'(?<![\w*])\*([^*\n]+)\*(?![\w*])'),
      (m) => m[1]!,
    );
    // Referências: endereços eletrônicos não ajudam em voz alta.
    s = s.replaceAll(RegExp(r'https?://\S+', caseSensitive: false), '');
    return s;
  }

  // --------------------------------------------------------------- LaTeX --

  String _latex(String s) {
    if (!s.contains(r'\') &&
        !s.contains(r'$') &&
        !s.contains('^') &&
        !s.contains('_{')) {
      return s;
    }
    final w = _w;
    s = s.replaceAll(RegExp(r'\$\$|\\\(|\\\)|\\\[|\\\]'), ' ');
    s = s.replaceAllMapped(RegExp(r'\$([^$\n]+)\$'), (m) => ' ${m[1]} ');
    // \frac{a}{b}, \sqrt[n]{x}, \sqrt{x}: aninhamento não é tentado.
    s = s.replaceAllMapped(
      RegExp(r'\\[dt]?frac\s*\{([^{}]*)\}\s*\{([^{}]*)\}'),
      (m) => _fraction(m[1]!, m[2]!),
    );
    s = s.replaceAllMapped(
      RegExp(r'\\sqrt\s*\[(\d+)\]\s*\{([^{}]*)\}'),
      (m) => _root(m[1]!, m[2]!),
    );
    s = s.replaceAllMapped(
      RegExp(r'\\sqrt\s*\{([^{}]*)\}'),
      (m) => _root('2', m[1]!),
    );
    s = s.replaceAllMapped(RegExp(r'\^\{([^{}]*)\}'), (m) => _power(m[1]!));
    s = s.replaceAllMapped(RegExp(r'\^(-?\w)'), (m) => _power(m[1]!));
    s = s.replaceAllMapped(
      RegExp(r'_\{([^{}]*)\}'),
      (m) => ' ${w.sub} ${m[1]} ',
    );
    s = s.replaceAllMapped(RegExp(r'_(\w)'), (m) => ' ${w.sub} ${m[1]} ');
    s = s.replaceAllMapped(RegExp(r'\\([A-Za-z]+)'), (m) {
      final word = w.latex[m[1]];
      if (word != null) return ' $word ';
      // Comando desconhecido: mantém o nome em vez de inventar leitura.
      return ' ${m[1]} ';
    });
    s = s.replaceAll(r'\%', '%').replaceAll(r'\,', ' ').replaceAll(r'\;', ' ');
    return s.replaceAll(RegExp(r'[{}]'), '');
  }

  String _fraction(String a, String b) {
    final simple = RegExp(r'^[\w.,]+$');
    if (simple.hasMatch(a) && simple.hasMatch(b)) return ' $a ${_w.over} $b ';
    return ' ${_w.fraction}, $a ${_w.over} $b, ${_w.endFraction} ';
  }

  String _root(String index, String radicand) {
    final name = switch (index) {
      '2' => _w.sqrt,
      '3' => _w.cbrt,
      _ => '${_w.rootIndex} $index ${_w.of}',
    };
    return RegExp(r'^[\w.,]+$').hasMatch(radicand)
        ? ' $name $radicand '
        : ' $name $radicand, ${_w.endRoot} ';
  }

  String _power(String exp) {
    final e = exp.trim();
    if (e == '2') return ' ${_w.squared} ';
    if (e == '3') return ' ${_w.cubed} ';
    return ' ${_w.raisedTo} ${e.replaceAll('-', '${_w.minus} ').replaceAll('−', '${_w.minus} ')} ';
  }

  // ------------------------------------------------------------ Símbolos --

  static const _sup = {
    '⁰': '0',
    '¹': '1',
    '²': '2',
    '³': '3',
    '⁴': '4',
    '⁵': '5',
    '⁶': '6',
    '⁷': '7',
    '⁸': '8',
    '⁹': '9',
    '⁻': '-',
    '⁺': '+',
  };
  static const _sub = {
    '₀': '0',
    '₁': '1',
    '₂': '2',
    '₃': '3',
    '₄': '4',
    '₅': '5',
    '₆': '6',
    '₇': '7',
    '₈': '8',
    '₉': '9',
  };

  String _symbols(String s) {
    final w = _w;
    // Cargas iônicas (Na⁺, SO₄²⁻) antes de tratar potências.
    s = s.replaceAllMapped(RegExp(r'([⁰¹²³⁴⁵⁶⁷⁸⁹]*)([⁺⁻])(?![⁰¹²³⁴⁵⁶⁷⁸⁹])'), (
      m,
    ) {
      final n = m[1]!.split('').map((c) => _sup[c]).join();
      final sign = m[2] == '⁺' ? w.plus : w.minus;
      return n.isEmpty ? ' $sign ' : ' $n $sign ';
    });
    s = s.replaceAllMapped(RegExp(r'[⁻⁺]?[⁰¹²³⁴⁵⁶⁷⁸⁹]+'), (m) {
      return _power(m[0]!.split('').map((c) => _sup[c]).join());
    });
    s = s.replaceAllMapped(RegExp(r'[₀-₉]+'), (m) {
      return _subscript(m[0]!.split('').map((c) => _sub[c]).join());
    });
    s = s.replaceAllMapped(RegExp(r'√\(([^()]*)\)'), (m) => _root('2', m[1]!));
    s = s.replaceAllMapped(RegExp(r'∛\(([^()]*)\)'), (m) => _root('3', m[1]!));
    s = s.replaceAllMapped(
      RegExp(r'√\s*([\w.,]+)'),
      (m) => ' ${w.sqrt} ${m[1]} ',
    );
    s = s.replaceAllMapped(
      RegExp(r'∛\s*([\w.,]+)'),
      (m) => ' ${w.cbrt} ${m[1]} ',
    );
    s = s.replaceAll('√', ' ${w.sqrt} ');
    s = s.replaceAllMapped(
      RegExp(r'(\d+(?:[.,]\d+)?)\s*%'),
      (m) => '${m[1]} ${w.percent}',
    );
    s = s.replaceAllMapped(
      RegExp(r'(?<![\d/])(\d+)/(\d+)(?![\d/])'),
      (m) => '${m[1]} ${w.over} ${m[2]}',
    );
    const single = {'½': 'half', '¼': 'quarter', '¾': 'threeQuarters'};
    s = s.replaceAllMapped(
      RegExp('[½¼¾]'),
      (m) => ' ${w.fractions[single[m[0]]]} ',
    );
    final table = <String, String>{
      '×': w.times,
      '÷': w.dividedBy,
      '·': w.times,
      '−': w.minus,
      '≤': w.lessEq,
      '≥': w.greaterEq,
      '≠': w.notEq,
      '≈': w.approx,
      '±': w.plusMinus,
      'π': w.pi,
      '∞': w.infinity,
      'Δ': w.delta,
      '→': w.arrow,
      '⇌': w.equilibrium,
      '∑': w.sum,
      '∫': w.integral,
      '≡': w.congruent,
      '∈': w.element,
      '∪': w.union,
      '∩': w.intersection,
    };
    table.forEach((k, v) => s = s.replaceAll(k, ' $v '));
    s = s.replaceAllMapped(RegExp(r'(?<=\s)=(?=\s)'), (_) => w.equals);
    s = s.replaceAllMapped(RegExp(r'(?<=\s)\+(?=\s)'), (_) => w.plus);
    s = s.replaceAllMapped(
      RegExp(r'(\d)\s*[°º]\s*C\b'),
      (m) => '${m[1]} ${w.celsius}',
    );
    s = s.replaceAllMapped(
      RegExp(r'(\d)\s*[°º]\s*F\b'),
      (m) => '${m[1]} ${w.fahrenheit}',
    );
    s = s.replaceAllMapped(RegExp(r'(\d)\s*°'), (m) => '${m[1]} ${w.degrees}');
    return s;
  }

  // ------------------------------------------------------------ Unidades --

  String _units(String s) {
    final w = _w;
    final keys = w.units.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    final alt = keys.map(RegExp.escape).join('|');
    return s.replaceAllMapped(
      RegExp('(\\d[\\d.,]*)\\s*($alt)(?![\\p{L}\\d])', unicode: true),
      (m) {
        final unit = w.units[m[2]]!;
        final plural = m[1] != '1';
        return '${m[1]} ${plural ? unit.$2 : unit.$1}';
      },
    );
  }

  // ---------------------------------------------------------- Abreviações --

  String _abbreviations(String s) {
    final w = _w;
    w.abbreviations.forEach((pattern, replacement) {
      s = s.replaceAllMapped(
        RegExp(pattern, caseSensitive: false, unicode: true),
        (m) => replacement,
      );
    });
    return s;
  }

  // -------------------------------------------------------------- Linhas --

  String _lines(String s) {
    s = s.replaceAll('\r', '');
    s = s.replaceAllMapped(
      RegExp(r'([^\n.!?:;,])[ \t]*\n+[ \t]*'),
      (m) => '${m[1]}. ',
    );
    s = s.replaceAll(RegExp(r'\s*\n+\s*'), ' ');
    s = s.replaceAll(RegExp(r'[ \t]{2,}'), ' ');
    s = s.replaceAllMapped(RegExp(r'\s+([.,;:!?])'), (m) => m[1]!);
    return s.trim();
  }
}

class _W {
  const _W({
    required this.squared,
    required this.cubed,
    required this.raisedTo,
    required this.sqrt,
    required this.cbrt,
    required this.rootIndex,
    required this.of,
    required this.endRoot,
    required this.over,
    required this.fraction,
    required this.endFraction,
    required this.percent,
    required this.times,
    required this.dividedBy,
    required this.plus,
    required this.minus,
    required this.equals,
    required this.lessEq,
    required this.greaterEq,
    required this.notEq,
    required this.approx,
    required this.plusMinus,
    required this.pi,
    required this.infinity,
    required this.delta,
    required this.arrow,
    required this.equilibrium,
    required this.sum,
    required this.integral,
    required this.congruent,
    required this.element,
    required this.union,
    required this.intersection,
    required this.celsius,
    required this.fahrenheit,
    required this.degrees,
    required this.sub,
    required this.fractions,
    required this.latex,
    required this.units,
    required this.abbreviations,
  });

  final String squared, cubed, raisedTo, sqrt, cbrt, rootIndex, of, endRoot;
  final String over, fraction, endFraction, percent, times, dividedBy;
  final String plus, minus, equals, lessEq, greaterEq, notEq, approx;
  final String plusMinus, pi, infinity, delta, arrow, equilibrium, sum;
  final String integral, congruent, element, union, intersection;
  final String celsius, fahrenheit, degrees, sub;
  final Map<String, String> fractions;
  final Map<String, String> latex;
  // símbolo -> (singular, plural)
  final Map<String, (String, String)> units;
  final Map<String, String> abbreviations;
}

const _pt = _W(
  squared: 'ao quadrado',
  cubed: 'ao cubo',
  raisedTo: 'elevado a',
  sqrt: 'raiz quadrada de',
  cbrt: 'raiz cúbica de',
  rootIndex: 'raiz de índice',
  of: 'de',
  endRoot: 'fim da raiz',
  over: 'sobre',
  fraction: 'fração',
  endFraction: 'fim da fração',
  percent: 'por cento',
  times: 'vezes',
  dividedBy: 'dividido por',
  plus: 'mais',
  minus: 'menos',
  equals: 'igual a',
  lessEq: 'menor ou igual a',
  greaterEq: 'maior ou igual a',
  notEq: 'diferente de',
  approx: 'aproximadamente',
  plusMinus: 'mais ou menos',
  pi: 'pi',
  infinity: 'infinito',
  delta: 'delta',
  arrow: 'seta para',
  equilibrium: 'equilíbrio químico',
  sum: 'somatório',
  integral: 'integral',
  congruent: 'congruente a',
  element: 'pertence a',
  union: 'união',
  intersection: 'interseção',
  celsius: 'graus Celsius',
  fahrenheit: 'graus Fahrenheit',
  degrees: 'graus',
  sub: 'índice',
  fractions: {
    'half': 'um meio',
    'quarter': 'um quarto',
    'threeQuarters': 'três quartos',
  },
  latex: {
    'times': 'vezes',
    'cdot': 'vezes',
    'div': 'dividido por',
    'pm': 'mais ou menos',
    'leq': 'menor ou igual a',
    'le': 'menor ou igual a',
    'geq': 'maior ou igual a',
    'ge': 'maior ou igual a',
    'neq': 'diferente de',
    'ne': 'diferente de',
    'approx': 'aproximadamente',
    'pi': 'pi',
    'alpha': 'alfa',
    'beta': 'beta',
    'gamma': 'gama',
    'delta': 'delta',
    'Delta': 'delta',
    'theta': 'teta',
    'lambda': 'lambda',
    'mu': 'mi',
    'omega': 'ômega',
    'Omega': 'ômega',
    'sigma': 'sigma',
    'infty': 'infinito',
    'circ': 'graus',
    'sum': 'somatório',
    'int': 'integral',
    'rightarrow': 'seta para',
    'to': 'tende a',
    'left': '',
    'right': '',
    'text': '',
    'mathrm': '',
    'cdots': 'e assim por diante',
    'ldots': 'e assim por diante',
    'log': 'log',
    'ln': 'logaritmo natural de',
    'sin': 'seno de',
    'cos': 'cosseno de',
    'tan': 'tangente de',
  },
  units: {
    'km/h': ('quilômetro por hora', 'quilômetros por hora'),
    'm/s²': ('metro por segundo ao quadrado', 'metros por segundo ao quadrado'),
    'm/s': ('metro por segundo', 'metros por segundo'),
    'km²': ('quilômetro quadrado', 'quilômetros quadrados'),
    'cm²': ('centímetro quadrado', 'centímetros quadrados'),
    'cm³': ('centímetro cúbico', 'centímetros cúbicos'),
    'm²': ('metro quadrado', 'metros quadrados'),
    'm³': ('metro cúbico', 'metros cúbicos'),
    'km': ('quilômetro', 'quilômetros'),
    'cm': ('centímetro', 'centímetros'),
    'mm': ('milímetro', 'milímetros'),
    'kg': ('quilograma', 'quilogramas'),
    'mg': ('miligrama', 'miligramas'),
    'mL': ('mililitro', 'mililitros'),
    'ml': ('mililitro', 'mililitros'),
    'Hz': ('hertz', 'hertz'),
    'mol': ('mol', 'mols'),
    'min': ('minuto', 'minutos'),
    'm': ('metro', 'metros'),
    'g': ('grama', 'gramas'),
    'L': ('litro', 'litros'),
    'N': ('newton', 'newtons'),
    'J': ('joule', 'joules'),
    'W': ('watt', 'watts'),
    'V': ('volt', 'volts'),
    'K': ('kelvin', 'kelvins'),
  },
  abbreviations: {
    r'\barts\.': 'artigos',
    r'\bart\.': 'artigo',
    r'\binc\.': 'inciso',
    r'\bincs\.': 'incisos',
    r'§§': 'parágrafos',
    r'§': 'parágrafo',
    r'\bn\.?\s?[ºo°]\s?(?=\d)': 'número ',
    r'\bparág\.': 'parágrafo',
  },
);

const _en = _W(
  squared: 'squared',
  cubed: 'cubed',
  raisedTo: 'to the power of',
  sqrt: 'square root of',
  cbrt: 'cube root of',
  rootIndex: 'root of index',
  of: 'of',
  endRoot: 'end of root',
  over: 'over',
  fraction: 'fraction',
  endFraction: 'end of fraction',
  percent: 'percent',
  times: 'times',
  dividedBy: 'divided by',
  plus: 'plus',
  minus: 'minus',
  equals: 'equals',
  lessEq: 'less than or equal to',
  greaterEq: 'greater than or equal to',
  notEq: 'not equal to',
  approx: 'approximately',
  plusMinus: 'plus or minus',
  pi: 'pi',
  infinity: 'infinity',
  delta: 'delta',
  arrow: 'arrow to',
  equilibrium: 'equilibrium',
  sum: 'sum',
  integral: 'integral',
  congruent: 'congruent to',
  element: 'belongs to',
  union: 'union',
  intersection: 'intersection',
  celsius: 'degrees Celsius',
  fahrenheit: 'degrees Fahrenheit',
  degrees: 'degrees',
  sub: 'sub',
  fractions: {
    'half': 'one half',
    'quarter': 'one quarter',
    'threeQuarters': 'three quarters',
  },
  latex: {
    'times': 'times',
    'cdot': 'times',
    'div': 'divided by',
    'pm': 'plus or minus',
    'leq': 'less than or equal to',
    'le': 'less than or equal to',
    'geq': 'greater than or equal to',
    'ge': 'greater than or equal to',
    'neq': 'not equal to',
    'ne': 'not equal to',
    'approx': 'approximately',
    'pi': 'pi',
    'alpha': 'alpha',
    'beta': 'beta',
    'gamma': 'gamma',
    'delta': 'delta',
    'Delta': 'delta',
    'theta': 'theta',
    'lambda': 'lambda',
    'mu': 'mu',
    'omega': 'omega',
    'Omega': 'omega',
    'sigma': 'sigma',
    'infty': 'infinity',
    'circ': 'degrees',
    'sum': 'sum',
    'int': 'integral',
    'rightarrow': 'arrow to',
    'to': 'tends to',
    'left': '',
    'right': '',
    'text': '',
    'mathrm': '',
    'cdots': 'and so on',
    'ldots': 'and so on',
    'log': 'log',
    'ln': 'natural log of',
    'sin': 'sine of',
    'cos': 'cosine of',
    'tan': 'tangent of',
  },
  units: {
    'km/h': ('kilometer per hour', 'kilometers per hour'),
    'm/s²': ('meter per second squared', 'meters per second squared'),
    'm/s': ('meter per second', 'meters per second'),
    'km²': ('square kilometer', 'square kilometers'),
    'cm²': ('square centimeter', 'square centimeters'),
    'cm³': ('cubic centimeter', 'cubic centimeters'),
    'm²': ('square meter', 'square meters'),
    'm³': ('cubic meter', 'cubic meters'),
    'km': ('kilometer', 'kilometers'),
    'cm': ('centimeter', 'centimeters'),
    'mm': ('millimeter', 'millimeters'),
    'kg': ('kilogram', 'kilograms'),
    'mg': ('milligram', 'milligrams'),
    'mL': ('milliliter', 'milliliters'),
    'ml': ('milliliter', 'milliliters'),
    'Hz': ('hertz', 'hertz'),
    'mol': ('mole', 'moles'),
    'min': ('minute', 'minutes'),
    'm': ('meter', 'meters'),
    'g': ('gram', 'grams'),
    'L': ('liter', 'liters'),
    'N': ('newton', 'newtons'),
    'J': ('joule', 'joules'),
    'W': ('watt', 'watts'),
    'V': ('volt', 'volts'),
    'K': ('kelvin', 'kelvins'),
  },
  abbreviations: {
    r'\barts\.': 'articles',
    r'\bart\.': 'article',
    r'§§': 'sections',
    r'§': 'section',
    r'\bno\.\s?(?=\d)': 'number ',
  },
);

const _es = _W(
  squared: 'al cuadrado',
  cubed: 'al cubo',
  raisedTo: 'elevado a',
  sqrt: 'raíz cuadrada de',
  cbrt: 'raíz cúbica de',
  rootIndex: 'raíz de índice',
  of: 'de',
  endRoot: 'fin de la raíz',
  over: 'sobre',
  fraction: 'fracción',
  endFraction: 'fin de la fracción',
  percent: 'por ciento',
  times: 'por',
  dividedBy: 'dividido por',
  plus: 'más',
  minus: 'menos',
  equals: 'igual a',
  lessEq: 'menor o igual que',
  greaterEq: 'mayor o igual que',
  notEq: 'distinto de',
  approx: 'aproximadamente',
  plusMinus: 'más o menos',
  pi: 'pi',
  infinity: 'infinito',
  delta: 'delta',
  arrow: 'flecha hacia',
  equilibrium: 'equilibrio químico',
  sum: 'sumatoria',
  integral: 'integral',
  congruent: 'congruente con',
  element: 'pertenece a',
  union: 'unión',
  intersection: 'intersección',
  celsius: 'grados Celsius',
  fahrenheit: 'grados Fahrenheit',
  degrees: 'grados',
  sub: 'subíndice',
  fractions: {
    'half': 'un medio',
    'quarter': 'un cuarto',
    'threeQuarters': 'tres cuartos',
  },
  latex: {
    'times': 'por',
    'cdot': 'por',
    'div': 'dividido por',
    'pm': 'más o menos',
    'leq': 'menor o igual que',
    'le': 'menor o igual que',
    'geq': 'mayor o igual que',
    'ge': 'mayor o igual que',
    'neq': 'distinto de',
    'ne': 'distinto de',
    'approx': 'aproximadamente',
    'pi': 'pi',
    'alpha': 'alfa',
    'beta': 'beta',
    'gamma': 'gamma',
    'delta': 'delta',
    'Delta': 'delta',
    'theta': 'theta',
    'lambda': 'lambda',
    'mu': 'mu',
    'omega': 'omega',
    'Omega': 'omega',
    'sigma': 'sigma',
    'infty': 'infinito',
    'circ': 'grados',
    'sum': 'sumatoria',
    'int': 'integral',
    'rightarrow': 'flecha hacia',
    'to': 'tiende a',
    'left': '',
    'right': '',
    'text': '',
    'mathrm': '',
    'cdots': 'y así sucesivamente',
    'ldots': 'y así sucesivamente',
    'log': 'log',
    'ln': 'logaritmo natural de',
    'sin': 'seno de',
    'cos': 'coseno de',
    'tan': 'tangente de',
  },
  units: {
    'km/h': ('kilómetro por hora', 'kilómetros por hora'),
    'm/s²': ('metro por segundo al cuadrado', 'metros por segundo al cuadrado'),
    'm/s': ('metro por segundo', 'metros por segundo'),
    'km²': ('kilómetro cuadrado', 'kilómetros cuadrados'),
    'cm²': ('centímetro cuadrado', 'centímetros cuadrados'),
    'cm³': ('centímetro cúbico', 'centímetros cúbicos'),
    'm²': ('metro cuadrado', 'metros cuadrados'),
    'm³': ('metro cúbico', 'metros cúbicos'),
    'km': ('kilómetro', 'kilómetros'),
    'cm': ('centímetro', 'centímetros'),
    'mm': ('milímetro', 'milímetros'),
    'kg': ('kilogramo', 'kilogramos'),
    'mg': ('miligramo', 'miligramos'),
    'mL': ('mililitro', 'mililitros'),
    'ml': ('mililitro', 'mililitros'),
    'Hz': ('hercio', 'hercios'),
    'mol': ('mol', 'moles'),
    'min': ('minuto', 'minutos'),
    'm': ('metro', 'metros'),
    'g': ('gramo', 'gramos'),
    'L': ('litro', 'litros'),
    'N': ('newton', 'newtons'),
    'J': ('julio', 'julios'),
    'W': ('vatio', 'vatios'),
    'V': ('voltio', 'voltios'),
    'K': ('kelvin', 'kelvin'),
  },
  abbreviations: {
    r'\barts\.': 'artículos',
    r'\bart\.': 'artículo',
    r'§§': 'párrafos',
    r'§': 'párrafo',
    r'\bn\.?\s?[ºo°]\s?(?=\d)': 'número ',
  },
);
