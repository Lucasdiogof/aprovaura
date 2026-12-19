// Dev-only visual harness for the Home cards (never shipped: lives in tool/).
// flutter build web --release -t tool/home_preview/main.dart -o build/home_preview
// Query: theme=light|dark, lang=pt|en|es, view=home|streaks, w=<logical width>.
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/home/l10n/home_strings.dart';
import 'package:aura/features/home/presentation/widgets/streak_card.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trails_home_section.dart';
import 'package:aura/features/practice/presentation/widgets/practice_cards.dart';
import 'package:aura/features/streak/domain/entities/streak.dart';

void main() {
  final q = Uri.base.queryParameters;
  final lang = switch (q['lang']) {
    'en' => AppLanguage.english,
    'es' => AppLanguage.spanish,
    _ => AppLanguage.portuguese,
  };
  final dark = q['theme'] != 'light';
  final width = double.tryParse(q['w'] ?? '') ?? 390;
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.dark : AppTheme.light,
      home: _Preview(lang: lang, view: q['view'] ?? 'home', width: width),
    ),
  );
}

class _Preview extends StatelessWidget {
  const _Preview({required this.lang, required this.view, required this.width});
  final AppLanguage lang;
  final String view;
  final double width;

  @override
  Widget build(BuildContext context) {
    final t = HomeStrings(lang);
    final children = view == 'streaks'
        ? [
            for (final d in [1, 7, 30, 100, 365, 1000]) ...[
              StreakCard(strings: t, status: StreakStatus(StreakPhase.fire, d)),
              const SizedBox(height: 8),
              StreakCard(strings: t, status: StreakStatus(StreakPhase.ice, d)),
              const SizedBox(height: 8),
            ],
          ]
        : [
            PracticeHero(
              icon: Icons.published_with_changes_rounded,
              eyebrow: switch (lang) {
                AppLanguage.portuguese => 'Revisar erros',
                AppLanguage.english => 'Review mistakes',
                AppLanguage.spanish => 'Repasar errores',
              },
              value: 154,
              unit: switch (lang) {
                AppLanguage.portuguese => 'questões para revisar',
                AppLanguage.english => 'questions to review',
                AppLanguage.spanish => 'preguntas para repasar',
              },
              cta: switch (lang) {
                AppLanguage.portuguese => 'Revisar agora',
                AppLanguage.english => 'Review now',
                AppLanguage.spanish => 'Repasar ahora',
              },
              onTap: () {},
            ),
            const SizedBox(height: 24),
            TrailsHomeSection(
              language: lang,
              onContinue: (_) {},
              onSeeAll: () {},
              data: const ContinueLearning(
                trackSlug: 'dc',
                trackTitle:
                    'Direito do consumidor: relações, responsabilidade e contratos',
                stepTitle: 'Relação de consumo',
                completedSteps: 0,
                stepCount: 5,
              ),
            ),
            const SizedBox(height: 24),
            StreakCard(
              strings: t,
              status: const StreakStatus(StreakPhase.fire, 7),
            ),
            const SizedBox(height: 8),
            StreakCard(
              strings: t,
              status: const StreakStatus(StreakPhase.ice, 3),
            ),
          ];
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: SizedBox(
            width: width - 40,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
