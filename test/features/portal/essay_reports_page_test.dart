import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aura/features/portal/data/portal_api.dart';
import 'package:aura/features/portal/presentation/pages/essay_reports_page.dart';
import '../../helpers/pump_app.dart';

Map<String, dynamic> _row(
  String id,
  String status, {
  String reason = 'incorrect',
  String? details,
}) => {
  'id': id,
  'created_at': '2027-01-10T10:00:00Z',
  'status': status,
  'reason': reason,
  'details': details,
  'evaluation_id': 'e-$id',
  'provider': 'groq',
  'model': 'm1',
  'prompt_version': 'v3',
  'total_score': 720,
  'reviewed_at': null,
  'resolution': null,
};

class _FakeApi implements PortalApi {
  final rows = [
    _row('a', 'open', details: 'a nota está errada'),
    _row('b', 'resolved', reason: 'offensive'),
  ];
  final calls = <String>[];
  @override
  Future<List<Map<String, dynamic>>> essayCorrectionReports({
    String? status = 'open',
    int limit = 50,
  }) async {
    calls.add('list:$status');
    return [
      for (final r in rows)
        if (status == null || r['status'] == status) r,
    ];
  }

  @override
  Future<void> resolveEssayCorrectionReport(
    String id,
    String status, {
    String? note,
  }) async {
    calls.add('resolve:$id:$status:$note');
    rows.firstWhere((r) => r['id'] == id)['status'] = status;
  }

  @override
  dynamic noSuchMethod(Invocation i) =>
      throw UnimplementedError('${i.memberName}');
}

void main() {
  Future<_FakeApi> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(1600, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final api = _FakeApi();
    await t.pumpApp(
      RepositoryProvider<PortalApi>.value(
        value: api,
        child: const Scaffold(
          body: SingleChildScrollView(child: EssayReportsPage()),
        ),
      ),
    );
    await t.pumpAndSettle();
    return api;
  }

  testWidgets('lista só as abertas por padrão, com motivo e texto do aluno', (
    t,
  ) async {
    final api = await pump(t);
    expect(api.calls, ['list:open']);
    expect(find.text('a nota está errada'), findsOneWidget);
    expect(find.text('Correção incorreta'), findsOneWidget);
    expect(find.byKey(const Key('report-b')), findsNothing);
  });

  testWidgets('marcar como tratada chama a RPC com a nota e recarrega', (
    t,
  ) async {
    final api = await pump(t);
    await t.tap(find.byKey(const Key('resolve-a')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('report-note')), 'revisado');
    await t.tap(find.byKey(const Key('report-confirm')));
    await t.pumpAndSettle();
    expect(api.calls, contains('resolve:a:resolved:revisado'));
    expect(find.byKey(const Key('report-a')), findsNothing);
  });

  testWidgets('filtro Todas pede status nulo', (t) async {
    final api = await pump(t);
    await t.tap(find.byKey(const Key('filter-all')));
    await t.pumpAndSettle();
    expect(api.calls.last, 'list:null');
    expect(find.byKey(const Key('report-b')), findsOneWidget);
  });
}
