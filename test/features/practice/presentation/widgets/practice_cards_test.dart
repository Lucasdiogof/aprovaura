import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/features/practice/presentation/widgets/practice_cards.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  Widget errors({int? count}) => Scaffold(
    body: ErrorsBanner(
      title: 'Revisar erros',
      tagline: 'Transforme seus erros em aprendizado.',
      count: count,
      unit: 'questões para revisar',
      allClearTitle: 'Tudo em dia',
      allClearBody: 'Nenhum erro pendente.',
      focused: false,
      onTap: () {},
    ),
  );

  testWidgets('mostra a quantidade real de erros', (tester) async {
    await tester.pumpApp(errors(count: 239));
    expect(find.text('239'), findsOneWidget);
    expect(find.text('questões para revisar'), findsOneWidget);
  });

  testWidgets('sem erros pendentes: estado positivo, sem número', (
    tester,
  ) async {
    await tester.pumpApp(errors(count: 0));
    expect(find.text('Tudo em dia'), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });

  testWidgets('contagem desconhecida: nenhum número inventado', (tester) async {
    await tester.pumpApp(errors());
    expect(find.text('Transforme seus erros em aprendizado.'), findsOneWidget);
    expect(find.text('0'), findsNothing);
    expect(find.text('Tudo em dia'), findsNothing);
  });
}
