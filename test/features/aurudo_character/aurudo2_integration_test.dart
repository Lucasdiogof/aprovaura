import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/aurudo_character/aurudo2_flag.dart';
import 'package:aura/features/aurudo_character/domain/aurudo_reaction_policy.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo2_scenes.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_catalog.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_character.dart';
import 'package:aura/features/aurudo_reaction/domain/entities/aurudo_reaction_type.dart';
import 'package:aura/features/aurudo_reaction/domain/entities/essay_reaction_tier.dart';

void main() {
  group('flag', () {
    test('build normal (sem define): Aurudo 2.0 ligado fora da web', () {
      expect(Aurudo2Flag.available, isTrue);
      expect(Aurudo2Flag.enabled.value, isTrue);
      expect(Aurudo2Flag.on, isTrue);
    });

    testWidgets('Aurudo2Switch segue o interruptor (rollback na hora)', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Aurudo2Switch(
            legacy: (_) => const Text('atual'),
            next: (_) => const Text('2.0'),
          ),
        ),
      );
      expect(find.text('2.0'), findsOneWidget);
      Aurudo2Flag.enabled.value = false;
      await tester.pump();
      expect(find.text('atual'), findsOneWidget);
      expect(find.text('2.0'), findsNothing);
      Aurudo2Flag.enabled.value = true;
    });
  });

  group('escada de formatos', () {
    test('só desce para o que está empacotado', () {
      const all = {
        AurudoBackend.stackedVideo,
        AurudoBackend.webp,
        AurudoBackend.still,
      };
      // o vídeo H.264 nunca entra sozinho (crash do toImageSync no Impeller GLES)
      expect(AurudoCharacter.pick(all), AurudoBackend.webp);
      const noWebp = {AurudoBackend.stackedVideo, AurudoBackend.still};
      expect(AurudoCharacter.pick(noWebp), AurudoBackend.still);
      // laboratório forçou o vídeo e ele falhou: desce para o WebP
      expect(
        AurudoCharacter.pick(all, AurudoBackend.stackedVideo),
        AurudoBackend.webp,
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

  group('assets de produção (fase 10)', () {
    const root = 'lib/assets/mascot/aurudo2_pilot';
    final manifest =
        jsonDecode(File('$root/manifest.json').readAsStringSync())
            as Map<String, dynamic>;
    final files = (manifest['files'] as Map)
        .cast<String, Map<String, dynamic>>();

    test('o manifesto lista só os 4 clipes de produção nas 2 resoluções e o '
        'still', () {
      expect(AurudoCatalog.production.map((c) => c.name), [
        'idle',
        'correct',
        'comfort',
        'celebrate',
      ]);
      expect(files.keys.toSet(), {
        for (final px in [360, 480])
          for (final c in AurudoCatalog.production) '$px/${c.name}.mp4',
        'still.webp',
      });
      for (final c in AurudoCatalog.production) {
        expect(c.set, AurudoCatalog.set);
        expect(c.videoAsset(360), startsWith('$root/'));
      }
    });

    test('cada arquivo bate em tamanho e sha256 com o manifesto', () {
      for (final MapEntry(:key, :value) in files.entries) {
        final f = File('$root/$key');
        expect(f.existsSync(), isTrue, reason: key);
        final bytes = f.readAsBytesSync();
        expect(bytes.length, value['bytes'], reason: key);
        expect(sha256.convert(bytes).toString(), value['sha256'], reason: key);
      }
      final extra = [
        for (final px in ['360', '480'])
          ...Directory(
            '$root/$px',
          ).listSync().map((e) => '$px/${e.uri.pathSegments.last}'),
      ].where((k) => !files.containsKey(k));
      expect(extra, isEmpty);
    });

    test('toda reação das telas cai num clipe de produção', () {
      for (final type in AurudoReactionType.values) {
        final tiers = type == AurudoReactionType.correctionReady
            ? [null, ...EssayReactionTier.values]
            : [null];
        for (final tier in tiers) {
          final (clip, then) = AurudoCatalog.forMove(
            aurudo2MoveFor(type, tier: tier),
          );
          expect(
            [clip, ...then].every(AurudoCatalog.production.contains),
            isTrue,
            reason: '$type/$tier',
          );
        }
      }
    });

    test('o pubspec empacota só o set de produção', () {
      final lines = File('pubspec.yaml')
          .readAsLinesSync()
          .map((l) => l.trim())
          .where((l) => l.startsWith('- lib/assets/mascot/aurudo2'));
      expect(lines.toSet(), {
        '- lib/assets/mascot/aurudo2_pilot/',
        '- lib/assets/mascot/aurudo2_pilot/360/',
        '- lib/assets/mascot/aurudo2_pilot/480/',
        '- lib/assets/mascot/aurudo2_pilot/webp/',
      });
    });
  });
}
