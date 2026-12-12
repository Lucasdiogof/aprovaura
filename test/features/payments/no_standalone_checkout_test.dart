import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guarda de produção: o único dinheiro que entra pelo Mercado Pago é Pix avulso (period fixo) ou assinatura de cartão
/// (preapproval), ambos concedidos pelo webhook. Checkout Pro com cartão avulso (preferência) NÃO é concedido pelo
/// webhook; portanto nenhum código de produção pode criar preferência nem oferecer esse caminho.
void main() {
  test('nenhum código de produção cria preferência (Checkout Pro avulso)', () {
    final files = <File>[
      ...Directory('supabase/functions')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.ts') && !f.path.endsWith('_test.ts')),
      ...Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')),
    ];
    for (final f in files) {
      final src = f.readAsStringSync();
      expect(src.contains('checkout/preferences'), isFalse, reason: f.path);
      expect(src.contains('sandbox_init_point'), isFalse, reason: f.path);
    }
  });

  test(
    'mp-checkout só cria Pix (payments) ou preapproval, e o app só envia pix|card',
    () {
      final edge = File(
        'supabase/functions/mp-checkout/index.ts',
      ).readAsStringSync();
      expect(edge.contains("['pix', 'card'].includes(b.method)"), isTrue);
      expect(
        RegExp(r"mp\('/(?!v1/payments|preapproval)").hasMatch(edge),
        isFalse,
      );
    },
  );
}
