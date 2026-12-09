import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/shared/widgets/active_tab_stack.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';

void main() {
  testWidgets('hidden tabs keep their state but run no animation', (
    tester,
  ) async {
    Widget stack(int i) => MaterialApp(
      theme: AppTheme.light,
      home: ActiveTabStack(
        index: i,
        children: const [
          Center(child: AppAuraLoader.medium()),
          Center(child: Text('second')),
        ],
      ),
    );

    await tester.pumpWidget(stack(0));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);

    // The loader tab is now hidden (still built): nothing may be ticking.
    await tester.pumpWidget(stack(1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(AppAuraLoader, skipOffstage: false), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);

    // Back in front: it resumes.
    await tester.pumpWidget(stack(0));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);
  });
}
