import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/theme_cubit.dart';
import 'package:aura/core/theme/theme_mode_label.dart';
import 'package:aura/features/profile/l10n/profile_strings.dart';
import 'package:aura/features/profile/presentation/widgets/theme_toggle_card.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';
import 'package:aura/shared/widgets/selectable_option_tile.dart';

class ThemeSettingsPage extends StatelessWidget {
  const ThemeSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = ProfileStrings(context.watch<LocaleCubit>().state);
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Column(
        children: [
          ModernAppBar(
            title: t.themePageTitle,
            subtitle: t.themePageSubtitle,
            showBackButton: true,
          ),
          Expanded(
            child: BlocBuilder<ThemeCubit, ThemeMode>(
              builder: (context, mode) {
                // System mode still resolves to light or dark somewhere --
                // the switch always shows that, never a third, ambiguous state.
                final isDark = mode == ThemeMode.dark
                    ? true
                    : mode == ThemeMode.light
                    ? false
                    : MediaQuery.platformBrightnessOf(context) ==
                          Brightness.dark;
                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: SelectableOptionTile(
                        title: themeModeLabel(ThemeMode.system, t.language),
                        description: t.themeOptionDescription(ThemeMode.system),
                        icon: Icons.brightness_auto_outlined,
                        selected: mode == ThemeMode.system,
                        onTap: () => context.read<ThemeCubit>().setMode(
                          ThemeMode.system,
                        ),
                      ),
                    ),
                    ThemeToggleCard(
                      isDark: isDark,
                      title: themeModeLabel(
                        isDark ? ThemeMode.dark : ThemeMode.light,
                        t.language,
                      ),
                      subtitle: isDark
                          ? t.themeToggleTapForLight
                          : t.themeToggleTapForDark,
                      onToggle: () => context.read<ThemeCubit>().setMode(
                        isDark ? ThemeMode.light : ThemeMode.dark,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
