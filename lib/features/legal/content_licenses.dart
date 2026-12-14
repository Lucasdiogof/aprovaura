import 'package:flutter/foundation.dart';

const _mitPermission = '''
Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.''';

const _mmmluNotice =
    '''
Parte dos exercícios do AprovAura deriva do conjunto MMMLU (versão em português do Brasil, release 325a01dc3e173cac1578df94120499aaca2e2504), tradução profissional do MMLU. São exercícios licenciados, não questões de provas oficiais. Enunciados podem ter recebido correções linguísticas; explicações são próprias do AprovAura. Cada exercício guarda o identificador do item original.

MMMLU — https://huggingface.co/datasets/openai/MMMLU
MIT License
Copyright (c) 2024 OpenAI
$_mitPermission

MMLU — Hendrycks, D., Burns, C., Kadavath, S., Arora, A., Basart, S., Tang, E., Song, D., & Steinhardt, J. (2021). Measuring Massive Multitask Language Understanding. https://arxiv.org/abs/2009.03300
MIT License
Copyright (c) 2020 Dan Hendrycks
$_mitPermission''';

bool _registered = false;

/// Registra a atribuição dos exercícios licenciados na página de licenças do Flutter.
void registerContentLicenses() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(
    () => Stream.value(
      const LicenseEntryWithLineBreaks([
        'Exercícios licenciados (MMMLU / MMLU)',
      ], _mmmluNotice),
    ),
  );
}
