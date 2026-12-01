import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/age/domain/age_status.dart';
import 'package:aura/features/essay/l10n/essay_strings.dart';
import 'package:aura/features/essay/presentation/widgets/essay_ai_access_note.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  const strings = EssayStrings(AppLanguage.portuguese);
  var informed = 0, asked = 0;

  Future<void> pump(WidgetTester t, AgeStatus? age) async {
    informed = 0;
    asked = 0;
    await t.pumpApp(
      Scaffold(
        body: EssayAiAccessNote(
          strings: strings,
          age: age,
          fallback: 'texto neutro',
          onInformAge: () => informed++,
          onAskGuardian: () => asked++,
        ),
      ),
    );
  }

  testWidgets('idade desconhecida: mensagem clara, redação preservada, atalho para a data', (t) async {
    await pump(t, const AgeStatus(known: false));
    expect(find.textContaining('precisamos saber sua idade'), findsOneWidget);
    expect(find.textContaining('nenhuma correção foi consumida'), findsOneWidget);
    await t.tap(find.text('Informar data de nascimento'));
    expect(informed, 1);
    expect(asked, 0);
  });

  testWidgets('menor sem autorização: atalho para pedir ao responsável', (t) async {
    await pump(t, const AgeStatus(known: true, minor: true, needsUse: true));
    expect(find.textContaining('depende da autorização de um responsável'), findsOneWidget);
    await t.tap(find.text('Pedir autorização ao responsável'));
    expect(asked, 1);
  });

  testWidgets('pedido pendente: aguarda, sem botão', (t) async {
    await pump(
      t,
      const AgeStatus(known: true, minor: true, needsUse: true, request: GuardianRequestInfo(status: 'pending')),
    );
    expect(find.textContaining('Aguardando a autorização do responsável'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
  });

  testWidgets('sem dado de idade: só o aviso neutro', (t) async {
    await pump(t, null);
    expect(find.text('texto neutro'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
  });

  testWidgets('adulto: só o aviso neutro', (t) async {
    await pump(t, const AgeStatus(known: true));
    expect(find.text('texto neutro'), findsOneWidget);
  });
}
