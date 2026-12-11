import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/aurudo_character/aurudo2_flag.dart';
import 'package:aura/features/aurudo_character/domain/aurudo_reaction_policy.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo2_scenes.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_character.dart';
import 'package:aura/features/aurudo_reaction/domain/entities/aurudo_reaction_type.dart';
import 'package:aura/features/aurudo_reaction/domain/entities/essay_reaction_tier.dart';

void main() {
  group('flag', () {
    test('build sem AURUDO2_LAB: indisponível mesmo ligando o interruptor', () {
      expect(Aurudo2Flag.available, isFalse);
      Aurudo2Flag.enabled.value = true;
      expect(Aurudo2Flag.on, isFalse);
      Aurudo2Flag.enabled.value = false;
    });

    testWidgets('Aurudo2Switch fora do laboratório só monta o atual', (
      tester,
    ) async {
      Aurudo2Flag.enabled.value = true;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Aurudo2Switch(
            legacy: (_) => const Text('atual'),
            next: (_) => const Text('2.0'),
          ),
        ),
      );
      expect(find.text('atual'), findsOneWidget);
      expect(find.text('2.0'), findsNothing);
      Aurudo2Flag.enabled.value = false;
    });
  });

  group('escada de formatos', () {
    test('só desce para o que está empacotado', () {
      const all = {
        AurudoBackend.stackedVideo,
        AurudoBackend.webp,
        AurudoBackend.still,
      };
      expect(AurudoCharacter.pick(all), AurudoBackend.stackedVideo);
      // mobile da fase 9: MP4 + still, sem biblioteca WebP
      const mobile = {AurudoBackend.stackedVideo, AurudoBackend.still};
      expect(
        AurudoCharacter.pick(mobile, AurudoBackend.webp),
        AurudoBackend.still,
      );
      // web: o player empilhado não existe; sem WebP empacotado fica a imagem
      expect(
        AurudoCharacter.pick(const {AurudoBackend.still}),
        AurudoBackend.still,
      );
      expect(AurudoCharacter.pick(const {}), AurudoBackend.still);
    });
  });

  testWidgets(
    'o halo de aura não muda o tamanho do mascote (não empurra o texto)',
    (tester) async {
      final key = GlobalKey<Aurudo2AuraPulseState>();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Aurudo2AuraPulse(
                  key: key,
                  size: 88,
                  child: const SizedBox.square(dimension: 88),
                ),
                const Text('título'),
              ],
            ),
          ),
        ),
      );
      final before = tester.getTopLeft(find.text('título'));
      key.currentState!.burst();
      await tester.pump(const Duration(milliseconds: 450));
      expect(tester.getSize(find.byKey(key)), const Size(88, 88));
      expect(tester.getTopLeft(find.text('título')), before);
      await tester.pumpAndSettle();
    },
  );

  group('reações nas telas', () {
    test('cada reação resolvida vira um gesto, sem regra nova', () {
      for (final t in [
        AurudoReactionType.perfectFarmAura,
        AurudoReactionType.great,
        AurudoReactionType.levelUp,
        AurudoReactionType.streakMilestone,
        AurudoReactionType.dailyGoalComplete,
      ]) {
        expect(aurudo2MoveFor(t), AurudoMove.celebrate, reason: t.name);
      }
      expect(aurudo2MoveFor(AurudoReactionType.encourage), AurudoMove.comfort);
      expect(aurudo2MoveFor(AurudoReactionType.writing), AurudoMove.rest);
      expect(
        aurudo2MoveFor(
          AurudoReactionType.correctionReady,
          tier: EssayReactionTier.encourage,
        ),
        AurudoMove.comfort,
        reason: 'a nota baixa acolhe, nunca envergonha',
      );
    });
  });
}
