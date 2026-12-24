import 'package:aura/shared/widgets/content_width.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery.fromView(
          view: tester.view,
          child: Builder(
            builder: (context) => ListView(
              children: [
                ...appColumnRows(context, [
                  for (var i = 0; i < 4; i++)
                    SizedBox(key: ValueKey(i), height: 40),
                ]),
                const AppActionWidth(
                  child: SizedBox(key: ValueKey('action'), height: 50),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Rect rect<T>(WidgetTester tester, T key) =>
      tester.getRect(find.byKey(ValueKey<T>(key)));

  testWidgets('tela larga: 3 colunas na largura toda e botão contido', (
    tester,
  ) async {
    await pump(tester, const Size(1900, 900));
    expect(rect(tester, 0).left, 0);
    expect(rect(tester, 2).right, 1900);
    expect(rect(tester, 1).top, rect(tester, 0).top);
    // A última linha incompleta mantém a largura das colunas.
    expect(rect(tester, 3).width, rect(tester, 0).width);
    expect(rect(tester, 'action').width, 480);
    expect(rect(tester, 'action').center.dx, 950);
  });

  testWidgets('celular: uma coluna de ponta a ponta', (tester) async {
    await pump(tester, const Size(412, 900));
    expect(rect(tester, 0).width, 412);
    expect(rect(tester, 1).top, greaterThan(rect(tester, 0).top));
    expect(rect(tester, 'action').width, 412);
  });
}
