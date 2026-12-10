import 'package:flutter_test/flutter_test.dart';
import 'package:aura/features/essay/data/essay_repository_impl.dart';

void main() {
  test('drops NUL, controls and lone surrogates, keeps real text', () {
    const ok = 'Ação é bom 😀\n\tfim\r\n';
    expect(sanitizeEssayText(ok), ok);
    expect(sanitizeEssayText('a\u0000b\u0007c\u0085d'), 'abcd');
    expect(sanitizeEssayText('x${String.fromCharCode(0xD800)}y'), 'xy');
    expect(sanitizeEssayText('x${String.fromCharCode(0xDC00)}y'), 'xy');
  });
}
