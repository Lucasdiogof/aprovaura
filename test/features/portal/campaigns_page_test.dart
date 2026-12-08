import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aura/features/portal/data/portal_api.dart';
import 'package:aura/features/portal/presentation/pages/campaigns_page.dart';
import '../../helpers/pump_app.dart';

Map<String, dynamic> _c(
  String id,
  num spend,
  int inst,
  int sign,
  int act,
  int d1,
) => {
  'campaign': 'apv01',
  'creative': id,
  'spend_brl': spend,
  'impressions': 1000,
  'clicks': 50,
  'installs': inst,
  'signups': sign,
  'first_question': sign,
  'active_students': act,
  'first_session': act,
  'd1': d1,
  'd7': 0,
  'd30': 0,
  'cost_per_install': inst == 0 ? null : spend / inst,
  'cost_per_signup': sign == 0 ? null : spend / sign,
  'cost_per_active_student': act == 0 ? null : spend / act,
};

class _FakeApi implements PortalApi {
  final saved = <String>[];
  @override
  Future<Map<String, dynamic>> campaignReport() async => {
    'campaigns': <dynamic>[],
    'creatives': [_c('cr01', 40, 10, 5, 2, 4), _c('cr02', 20, 10, 5, 0, 1)],
  };

  @override
  Future<void> saveCampaignMetrics({
    required String campaign,
    required String creative,
    required DateTime day,
    required double spend,
    required int impressions,
    required int clicks,
  }) async => saved.add('$campaign/$creative/$spend/$impressions/$clicks');

  @override
  dynamic noSuchMethod(Invocation i) =>
      throw UnimplementedError('${i.memberName}');
}

void main() {
  testWidgets('mostra totais, custos e retenção agregados e grava números', (
    t,
  ) async {
    t.view.physicalSize = const Size(1600, 2200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final api = _FakeApi();
    await t.pumpApp(
      RepositoryProvider<PortalApi>.value(
        value: api,
        child: const Scaffold(
          body: SingleChildScrollView(child: CampaignsPage()),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(
      find.text('R\$ 60.00'),
      findsWidgets,
    ); // investimento total e custo por ativo? (60/2=30) abaixo
    expect(find.text('R\$ 3.00'), findsWidgets); // custo por instalação 60/20
    expect(find.text('R\$ 6.00'), findsWidgets); // custo por cadastro 60/10
    expect(
      find.text('R\$ 30.00'),
      findsWidgets,
    ); // custo por estudante ativo 60/2
    expect(find.text('25.0%'), findsWidgets); // D1 5/20
    expect(find.text('apv01 / cr01'), findsOneWidget);
    await t.enterText(
      find.widgetWithText(TextField, 'Investimento (R\$)'),
      '20,5',
    );
    await t.enterText(find.widgetWithText(TextField, 'Impressões'), '900');
    await t.enterText(find.widgetWithText(TextField, 'Cliques'), '30');
    await t.enterText(find.widgetWithText(TextField, 'Criativo'), 'cr03');
    await t.tap(find.text('Salvar'));
    await t.pumpAndSettle();
    expect(api.saved, ['apv01/cr03/20.5/900/30']);
  });
}
