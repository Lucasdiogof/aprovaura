import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aura/features/portal/data/portal_api.dart';
import 'package:aura/features/portal/presentation/pages/flashcard_review_page.dart';
import '../../helpers/pump_app.dart';

Map<String, dynamic> _row(
  int i, {
  bool published = false,
  bool stale = false,
  bool approvedEn = false,
}) => {
  'id': 'FC-testmat-fc300001-${i.toString().padLeft(4, '0')}',
  'version': 2,
  'subject': 'matematica',
  'catalog_node_id': 'n',
  'node_title': 'Tópico sintético',
  'kind': 'conceito',
  'level': 'fundamental',
  'review_state': published ? 'aprovada' : 'rascunho',
  'published': published,
  'front_md': 'FRENTE SINTETICA $i',
  'back_md': r'VERSO SINTETICO $x^2$',
  'hint_md': null,
  'refs': const [],
  'tags': const [],
  'versions': 2,
  'translations': [
    {
      'locale': 'en',
      'source_version': stale ? 1 : 2,
      'revision': 1,
      'approved': approvedEn,
      'stale': stale,
      'front_md': 'SYNTHETIC FRONT',
      'back_md': 'SYNTHETIC BACK',
      'hint_md': null,
    },
  ],
};

class _FakeApi implements PortalApi {
  final all = [for (var i = 1; i <= 25; i++) _row(i, stale: i == 3)];
  final calls = <String>[];
  @override
  Future<List<Map<String, dynamic>>> flashcardReviews({
    String state = 'attention',
    String? subject,
    String? locale,
    String? after,
    int limit = 20,
  }) async {
    calls.add(
      'list:$state:${subject ?? '-'}:${locale ?? '-'}:${after ?? '-'}:$limit',
    );
    final rest = all.where(
      (r) => after == null || (r['id'] as String).compareTo(after) > 0,
    );
    return rest.take(limit).toList();
  }

  @override
  Future<Map<String, dynamic>> flashcardHistory(String id) async => {
    'versions': [
      {'version': 2, 'imported_at': '2027-01-10T10:00:00Z'},
      {'version': 1, 'imported_at': '2027-01-01T10:00:00Z'},
    ],
    'translations': const [],
  };

  @override
  Future<void> reviewFlashcard(String id, int version, bool publish) async {
    calls.add('review:$id:v$version:$publish');
    all.firstWhere((r) => r['id'] == id)['published'] = publish;
  }

  @override
  Future<void> reviewFlashcardTranslation(
    String id,
    String locale,
    int sv,
    int rev,
    bool approve,
  ) async {
    calls.add('tr:$id:$locale:$sv:$rev:$approve');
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
          body: SingleChildScrollView(child: FlashcardReviewPage()),
        ),
      ),
    );
    await t.pumpAndSettle();
    return api;
  }

  testWidgets('pagina de 20 e carrega mais por chave, sem trazer tudo', (
    t,
  ) async {
    final api = await pump(t);
    expect(api.calls.first, 'list:attention:-:-:-:20');
    expect(find.textContaining('FRENTE SINTETICA'), findsNWidgets(20));
    await t.ensureVisible(find.byKey(const Key('flashcard-review-more')));
    await t.tap(find.byKey(const Key('flashcard-review-more')));
    await t.pumpAndSettle();
    expect(api.calls.last, 'list:attention:-:-:FC-testmat-fc300001-0020:20');
    expect(find.textContaining('FRENTE SINTETICA'), findsNWidgets(25));
    expect(find.byKey(const Key('flashcard-review-more')), findsNothing);
  });

  testWidgets('aprovar exige confirmacao e envia a versao exata exibida', (
    t,
  ) async {
    final api = await pump(t);
    final b = find.byKey(const Key('approve-FC-testmat-fc300001-0001'));
    await t.ensureVisible(b);
    await t.tap(b);
    await t.pumpAndSettle();
    expect(
      api.calls.where((c) => c.startsWith('review')),
      isEmpty,
      reason: 'ainda sem confirmar',
    );
    await t.tap(find.text('Aprovar').last);
    await t.pumpAndSettle();
    expect(api.calls, contains('review:FC-testmat-fc300001-0001:v2:true'));
  });

  testWidgets('traducao desatualizada e identificada e nao pode ser aprovada', (
    t,
  ) async {
    await pump(t);
    expect(find.textContaining('Desatualizada'), findsOneWidget);
    expect(
      find.byKey(const Key('tr-approve-FC-testmat-fc300001-0003-en')),
      findsNothing,
    );
    expect(
      find.byKey(const Key('tr-approve-FC-testmat-fc300001-0001-en')),
      findsOneWidget,
    );
  });

  testWidgets('aprovar traducao e historico', (t) async {
    final api = await pump(t);
    final b = find.byKey(const Key('tr-approve-FC-testmat-fc300001-0001-en'));
    await t.ensureVisible(b);
    await t.tap(b);
    await t.pumpAndSettle();
    expect(api.calls, contains('tr:FC-testmat-fc300001-0001:en:2:1:true'));
    final h = find.byKey(const Key('history-FC-testmat-fc300001-0001'));
    await t.ensureVisible(h);
    await t.tap(h);
    await t.pumpAndSettle();
    expect(find.textContaining('v1 ·'), findsWidgets);
  });
}
