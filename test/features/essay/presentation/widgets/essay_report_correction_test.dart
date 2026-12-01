import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/essay/domain/repositories/essay_repository.dart';
import 'package:aura/features/essay/l10n/essay_strings.dart';
import 'package:aura/features/essay/presentation/widgets/essay_report_correction.dart';

import '../../../../helpers/pump_app.dart';

class _MockRepo extends Mock implements EssayRepository {}

const _t = EssayStrings(AppLanguage.portuguese);

void main() {
  late _MockRepo repo;
  setUp(() {
    repo = _MockRepo();
    when(
      () => repo.getCorrectionReportStatus(any()),
    ).thenAnswer((_) async => const Success<String?>(null));
  });

  Future<void> pump(WidgetTester tester) => tester.pumpApp(
    EssayReportCorrection(submissionId: 's1', repository: repo, strings: _t),
  );

  testWidgets('envia motivo escolhido e texto, e confirma o recebimento', (
    tester,
  ) async {
    when(
      () => repo.reportCorrection(any(), any(), details: any(named: 'details')),
    ).thenAnswer((_) async => const Success(null));
    await pump(tester);
    await tester.tap(find.text(_t.reportAction));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_t.reportReasonOffensive));
    await tester.enterText(find.byType(TextField), 'ofensiva mesmo');
    await tester.tap(find.text(_t.reportSend));
    await tester.pumpAndSettle();
    verify(
      () => repo.reportCorrection('s1', 'offensive', details: 'ofensiva mesmo'),
    ).called(1);
    expect(find.text(_t.reportSent), findsOneWidget);
    expect(find.text(_t.reportAction), findsNothing);
  });

  testWidgets('falha do servidor mostra erro e mantém a folha aberta', (
    tester,
  ) async {
    when(
      () => repo.reportCorrection(any(), any(), details: any(named: 'details')),
    ).thenAnswer((_) async => Error(ServerFailure()));
    await pump(tester);
    await tester.tap(find.text(_t.reportAction));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_t.reportSend));
    await tester.pumpAndSettle();
    expect(find.text(_t.reportFailed), findsOneWidget);
    expect(find.text(_t.reportSend), findsOneWidget);
  });

  testWidgets('denúncia já existente aparece como enviada', (tester) async {
    when(
      () => repo.getCorrectionReportStatus(any()),
    ).thenAnswer((_) async => const Success<String?>('open'));
    await pump(tester);
    await tester.pump();
    expect(find.text(_t.reportSent), findsOneWidget);
  });
}
