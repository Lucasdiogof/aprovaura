import 'package:flutter_test/flutter_test.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/practice/l10n/practice_strings.dart';

void main() {
  test('contador de questões: singular, plural e milhar por idioma', () {
    const pt = PracticeStrings(AppLanguage.portuguese);
    const en = PracticeStrings(AppLanguage.english);
    const es = PracticeStrings(AppLanguage.spanish);
    expect(pt.questionCount(1), '1 questão');
    expect(pt.questionCount(100), '100 questões');
    expect(pt.questionCount(1735), '1.735 questões');
    expect(en.questionCount(1), '1 question');
    expect(en.questionCount(1735), '1,735 questions');
    expect(es.questionCount(1), '1 pregunta');
    expect(es.questionCount(1735), '1.735 preguntas');
  });
}
