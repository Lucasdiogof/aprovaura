import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/features/practice/presentation/widgets/practice_cards.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  testWidgets('o herói mostra o número real como protagonista', (tester) async {
    await tester.pumpApp(
      Scaffold(
        body: PracticeHero(
          icon: Icons.bolt_rounded,
          eyebrow: 'Revisar erros',
          value: 239,
          unit: 'questões para revisar',
          body: 'Transforme seus erros em aprendizado.',
          cta: 'Revisar agora',
          onTap: () {},
        ),
      ),
    );
    expect(find.text('239'), findsOneWidget);
    expect(find.text('questões para revisar'), findsOneWidget);
    expect(find.text('Revisar agora'), findsOneWidget);
  });

  testWidgets('o herói sem número usa o título', (tester) async {
    await tester.pumpApp(
      Scaffold(
        body: PracticeHero(
          icon: Icons.bolt_rounded,
          eyebrow: 'Prática rápida',
          title: 'Treine agora',
          body: 'Questões variadas.',
          cta: 'Começar',
          onTap: () {},
        ),
      ),
    );
    expect(find.text('Treine agora'), findsOneWidget);
    expect(find.text('Começar'), findsOneWidget);
  });

  testWidgets('o tile responde ao toque', (tester) async {
    var taps = 0;
    await tester.pumpApp(
      Scaffold(
        body: PracticeTile(
          icon: Icons.style_rounded,
          title: 'Flashcards',
          subtitle: 'Revisão espaçada',

          onTap: () => taps++,
        ),
      ),
    );
    await tester.tap(find.text('Flashcards'));
    expect(taps, 1);
  });
}
