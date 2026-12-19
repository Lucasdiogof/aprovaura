import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/home/l10n/home_strings.dart';
import 'package:aura/features/home/presentation/widgets/streak_card.dart';
import 'package:aura/features/streak/domain/entities/streak.dart';
import 'package:aura/shared/widgets/aura/aura_animated_border.dart';

Widget _host(
  StreakStatus status, {
  AppLanguage language = AppLanguage.portuguese,
  double width = 360,
  double textScale = 1,
  bool reduceMotion = false,
  ThemeData? theme,
}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  home: MediaQuery(
    data: MediaQueryData(
      size: Size(width, 800),
      textScaler: TextScaler.linear(textScale),
      disableAnimations: reduceMotion,
    ),
    child: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: StreakCard(strings: HomeStrings(language), status: status),
        ),
      ),
    ),
  ),
);

void main() {
  group('textos', () {
    test('singular e plural nos três idiomas', () {
      const pt = HomeStrings(AppLanguage.portuguese);
      const en = HomeStrings(AppLanguage.english);
      const es = HomeStrings(AppLanguage.spanish);
      expect(pt.streakDaysCount(1), 'Sequência de 1 dia estudando');
      expect(pt.streakDaysCount(7), 'Sequência de 7 dias estudando');
      expect(pt.streakIceCount(1), 'Sequência de 1 dia sem estudar');
      expect(pt.streakIceCount(3), 'Sequência de 3 dias sem estudar');
      expect(en.streakDaysCount(7), '7-day study streak');
      expect(en.streakIceCount(1), '1 day without studying');
      expect(en.streakIceCount(15), '15 days without studying');
      expect(es.streakDaysCount(1), 'Racha de 1 día estudiando');
      expect(es.streakIceCount(1), 'Racha de 1 día sin estudiar');
      expect(es.streakIceCount(3), 'Racha de 3 días sin estudiar');
    });
  });

  group('uma única linha, sem corte nem reticências', () {
    for (final lang in AppLanguage.values) {
      for (final width in [280.0, 320.0, 390.0, 768.0]) {
        for (final days in [1, 7, 30, 100, 365, 1000]) {
          for (final fire in [true, false]) {
            testWidgets('${lang.name} ${fire ? 'fogo' : 'gelo'} $days d '
                '${width.toInt()}px', (t) async {
              await t.pumpWidget(
                _host(
                  StreakStatus(fire ? StreakPhase.fire : StreakPhase.ice, days),
                  language: lang,
                  width: width,
                ),
              );
              expect(t.takeException(), isNull);
              final label = fire
                  ? HomeStrings(lang).streakDaysCount(days)
                  : HomeStrings(lang).streakIceCount(days);
              final text = t.widget<Text>(find.text(label));
              expect(text.maxLines, 1);
              expect(text.softWrap, isFalse);
              expect(text.overflow, isNot(TextOverflow.ellipsis));
              // The FittedBox keeps the whole sentence inside the card.
              final card = t.getRect(find.byType(StreakCard));
              expect(
                t.getRect(find.text(label)).right,
                lessThanOrEqualTo(card.right),
              );
            });
          }
        }
      }
    }

    testWidgets('fonte maior que o padrão ainda cabe em uma linha', (t) async {
      await t.pumpWidget(
        _host(
          const StreakStatus(StreakPhase.ice, 1000),
          width: 320,
          textScale: 1.4,
        ),
      );
      expect(t.takeException(), isNull);
      expect(
        t
            .widget<Text>(find.text('Sequência de 1000 dias sem estudar'))
            .maxLines,
        1,
      );
    });

    testWidgets('escala extrema de acessibilidade quebra em vez de encolher', (
      t,
    ) async {
      await t.pumpWidget(
        _host(
          const StreakStatus(StreakPhase.fire, 1000),
          width: 320,
          textScale: 3,
        ),
      );
      expect(t.takeException(), isNull);
      expect(
        t.widget<Text>(find.text('Sequência de 1000 dias estudando')).maxLines,
        2,
      );
    });
  });

  group('estados', () {
    testWidgets('fogo: chama animada; gelo: floco; nenhum mostra os dois', (
      t,
    ) async {
      await t.pumpWidget(_host(const StreakStatus(StreakPhase.fire, 3)));
      expect(find.byIcon(Icons.ac_unit_rounded), findsNothing);
      await t.pumpWidget(_host(const StreakStatus(StreakPhase.ice, 3)));
      expect(find.byIcon(Icons.ac_unit_rounded), findsOneWidget);
    });

    testWidgets('novo usuário: "Comece sua sequência", sem número e sem gelo', (
      t,
    ) async {
      await t.pumpWidget(_host(StreakStatus.none));
      expect(find.text('Comece sua sequência'), findsOneWidget);
      expect(find.byIcon(Icons.ac_unit_rounded), findsNothing);
      expect(find.textContaining('sem estudar'), findsNothing);
    });

    testWidgets('o subtítulo antigo não existe mais', (t) async {
      await t.pumpWidget(_host(const StreakStatus(StreakPhase.fire, 1)));
      expect(find.textContaining('Faça uma atividade'), findsNothing);
      expect(find.textContaining('hábito'), findsNothing);
    });

    for (final dark in [false, true]) {
      testWidgets('tema ${dark ? 'escuro' : 'claro'} renderiza fogo e gelo', (
        t,
      ) async {
        for (final phase in [StreakPhase.fire, StreakPhase.ice]) {
          await t.pumpWidget(
            _host(
              StreakStatus(phase, 12),
              theme: dark ? AppTheme.dark : AppTheme.light,
            ),
          );
          await t.pump(const Duration(milliseconds: 700));
          expect(t.takeException(), isNull);
        }
      });
    }

    testWidgets('a animação da borda não reconstrói o conteúdo do card', (
      t,
    ) async {
      var builds = 0;
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: AuraAnimatedBorder(
              active: true,
              borderRadius: 16,
              beams: 2,
              child: Builder(
                builder: (_) {
                  builds++;
                  return const SizedBox(width: 200, height: 60);
                },
              ),
            ),
          ),
        ),
      );
      final first = builds;
      for (var i = 0; i < 60; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(
        builds,
        first,
        reason: 'só o painter repinta; o filho não rebuilda',
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('movimento reduzido: sem animação em andamento', (t) async {
      await t.pumpWidget(
        _host(const StreakStatus(StreakPhase.fire, 5), reduceMotion: true),
      );
      await t.pump(const Duration(seconds: 1));
      expect(t.takeException(), isNull);
      expect(t.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('semântica fala a frase inteira uma vez', (t) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(_host(const StreakStatus(StreakPhase.ice, 3)));
      expect(
        find.bySemanticsLabel('Sequência de 3 dias sem estudar'),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
