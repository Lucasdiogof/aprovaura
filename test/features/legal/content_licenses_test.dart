import 'package:aura/features/legal/content_licenses.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'atribuição MMMLU/MMLU registrada uma única vez com avisos MIT',
    () async {
      registerContentLicenses();
      registerContentLicenses();
      final entries = await LicenseRegistry.licenses
          .where(
            (e) => e.packages.contains('Exercícios licenciados (MMMLU / MMLU)'),
          )
          .toList();
      expect(entries, hasLength(1));
      final text = entries.single.paragraphs.map((p) => p.text).join('\n');
      expect(text, contains('Copyright (c) 2024 OpenAI'));
      expect(text, contains('Copyright (c) 2020 Dan Hendrycks'));
      expect(text, contains('não questões de provas oficiais'));
    },
  );
}
