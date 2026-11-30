import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/subjects/presentation/widgets/subject_tile.dart';

void main() {
  group(SubjectTile, () {
    testWidgets('shows label, description and caption; tap fires onTap', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SubjectTile(
              icon: Icons.calculate_outlined,
              accentColor: Colors.orange,
              label: 'Matemática',
              description: 'Exercícios e desafios.',
              caption: '7 questões',
              onTap: () => tapped = true,
            ),
          ),
        ),
      );
      expect(find.text('Exercícios e desafios.'), findsOneWidget);
      expect(find.text('7 questões'), findsOneWidget);
      await tester.tap(find.text('Matemática'));
      expect(tapped, isTrue);
    });
  });
}
