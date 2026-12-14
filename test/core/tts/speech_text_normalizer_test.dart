import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/tts/speech_text_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String pt(String s) =>
      const SpeechTextNormalizer(AppLanguage.portuguese).normalize(s);
  String en(String s) =>
      const SpeechTextNormalizer(AppLanguage.english).normalize(s);
  String es(String s) =>
      const SpeechTextNormalizer(AppLanguage.spanish).normalize(s);

  group('potências, raízes, frações', () {
    test('quadrado e cubo', () {
      expect(pt('x² + y³'), 'x ao quadrado mais y ao cubo');
      expect(pt(r'$x^2$'), 'x ao quadrado');
      expect(pt('10⁶'), '10 elevado a 6');
      expect(pt('10⁻³'), '10 elevado a menos 3');
    });
    test('raízes', () {
      expect(pt('√9'), 'raiz quadrada de 9');
      expect(pt('√(x+1)'), 'raiz quadrada de x+1, fim da raiz');
      expect(pt(r'\sqrt[3]{8}'), 'raiz cúbica de 8');
    });
    test('frações', () {
      expect(pt(r'\frac{1}{2}'), '1 sobre 2');
      expect(pt(r'\frac{a+b}{2}'), 'fração, a+b sobre 2, fim da fração');
      expect(pt('½'), 'um meio');
      expect(pt('3/4 do total'), '3 sobre 4 do total');
    });
    test('datas não viram fração', () {
      expect(pt('em 12/05/2020'), 'em 12/05/2020');
    });
  });

  group('unidades e símbolos', () {
    test('porcentagem e unidades', () {
      expect(pt('25%'), '25 por cento');
      expect(pt('10 km'), '10 quilômetros');
      expect(pt('1 km'), '1 quilômetro');
      expect(pt('20 m/s'), '20 metros por segundo');
      expect(pt('9,8 m/s²'), '9,8 metros por segundo ao quadrado');
      expect(pt('5 m²'), '5 metros quadrados');
      expect(pt('37 °C'), '37 graus Celsius');
    });
    test('não confunde letras comuns com unidade', () {
      expect(pt('Questão em marco'), 'Questão em marco');
      expect(pt('10 mais 5'), '10 mais 5');
    });
    test('operadores', () {
      expect(pt('a ≤ b'), 'a menor ou igual a b');
      expect(pt('2 × 3'), '2 vezes 3');
    });
    test('química', () {
      expect(pt('H₂O'), 'H 2 O');
      expect(pt('Na⁺'), 'Na mais');
      expect(pt('CO₂ → CO'), 'CO 2 seta para CO');
    });
  });

  group('markdown, html e referências', () {
    test('markdown', () {
      expect(
        pt('**Atenção** ao _texto_ e `código`'),
        'Atenção ao _texto_ e código',
      );
      expect(pt('[lei](http://x.com/a)'), 'lei');
      expect(pt('![](http://x.com/a.png)'), '');
    });
    test('html', () {
      expect(pt('H<sub>2</sub>O &amp; x<sup>2</sup>'), 'H 2 O & x ao quadrado');
      expect(pt('<p>um</p><p>dois</p>'), 'um. dois.');
    });
    test('referência sem endereço', () {
      expect(
        pt('Disponível em: https://exemplo.gov.br/a. Acesso em: 1 jan.'),
        'Disponível em: Acesso em: 1 jan.',
      );
    });
    test('quebras de linha viram pausa', () {
      expect(
        pt('linha um\nlinha dois.\nterceira'),
        'linha um. linha dois. terceira',
      );
    });
  });

  group('direito', () {
    test('artigos e incisos', () {
      expect(
        pt('art. 5º, inc. III, § 2º'),
        'artigo 5º, inciso III, parágrafo 2º',
      );
    });
  });

  group('idiomas', () {
    test('inglês e espanhol', () {
      expect(en('x² and 25%'), 'x squared and 25 percent');
      expect(en('10 km'), '10 kilometers');
      expect(es('x² y 25%'), 'x al cuadrado y 25 por ciento');
      expect(es('√9'), 'raíz cuadrada de 9');
    });
  });
}
