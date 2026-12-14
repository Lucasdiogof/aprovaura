import 'dart:async';

import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/core/tts/speech_controller.dart';
import 'package:aura/shared/widgets/speak_question_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class _Engine implements SpeechEngine {
  final spoken = <String>[];
  Completer<void>? _gate;

  @override
  Future<bool> prepare(String languageTag) async => true;

  @override
  Future<void> speak(String text) async {
    spoken.add(text);
    _gate = Completer();
    await _gate!.future;
  }

  @override
  Future<void> stop() async {
    if (_gate != null && !_gate!.isCompleted) _gate!.complete();
  }
}

void main() {
  late _Engine engine;
  late SpeechController controller;
  setUp(() {
    engine = _Engine();
    controller = SpeechController(engine);
  });

  Widget app(Widget body) => MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: body),
  );

  Widget button({String id = 'q1', bool answered = false}) =>
      SpeakQuestionButton(
        questionId: id,
        prompt: 'Quanto é 2²?',
        options: const ['4', '8'],
        language: AppLanguage.portuguese,
        answered: answered,
        controller: controller,
      );

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(app(button()));
    await tester.tap(find.byTooltip('Ouvir a questão'));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('toque lê, novo toque interrompe', (tester) async {
    await start(tester);
    expect(engine.spoken.single, contains('2 ao quadrado'));
    expect(find.byTooltip('Parar a leitura'), findsOneWidget);
    await tester.tap(find.byTooltip('Parar a leitura'));
    await tester.pump();
    expect(find.byTooltip('Ouvir a questão'), findsOneWidget);
    expect(controller.activeKey, isNull);
  });

  testWidgets('trocar de questão interrompe', (tester) async {
    await start(tester);
    await tester.pumpWidget(app(button(id: 'q2')));
    expect(controller.activeKey, isNull);
  });

  testWidgets('responder interrompe', (tester) async {
    await start(tester);
    await tester.pumpWidget(app(button(answered: true)));
    expect(controller.activeKey, isNull);
  });

  testWidgets('sair da tela interrompe', (tester) async {
    await start(tester);
    await tester.pumpWidget(app(const SizedBox()));
    expect(controller.activeKey, isNull);
  });

  testWidgets('app em segundo plano interrompe', (tester) async {
    await start(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(controller.activeKey, isNull);
  });
}
