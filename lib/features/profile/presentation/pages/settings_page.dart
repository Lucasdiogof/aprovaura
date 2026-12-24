import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/router/app_route_observer.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/core/theme/theme_cubit.dart';
import 'package:aura/core/theme/theme_mode_label.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';
import 'package:aura/features/paywall/presentation/widgets/my_subscription_tile.dart';
import 'package:aura/features/profile/l10n/profile_strings.dart';
import 'package:aura/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:aura/features/profile/presentation/pages/about_page.dart';
import 'package:aura/features/profile/presentation/pages/language_settings_page.dart';
import 'package:aura/features/profile/presentation/pages/my_account_page.dart';
import 'package:aura/features/profile/presentation/pages/theme_settings_page.dart';
import 'package:aura/features/profile/presentation/widgets/settings_group.dart';
import 'package:aura/features/profile/presentation/widgets/settings_tile.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';
import 'package:aura/shared/widgets/section_label.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  void _openMyAccount(BuildContext context) {
    final cubit = context.read<ProfileCubit>();
    final state = cubit.state;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: MyAccountPage(
            initialName: state.profile?.name ?? '',
            initialUsername: state.profile?.username,
            email: state.authUser.email,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = ProfileStrings(context.watch<LocaleCubit>().state);
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Column(
        children: [
          ModernAppBar(
            title: t.settingsPageTitle,
            subtitle: t.settingsPageSubtitle,
            showBackButton: true,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
              children: [
                _PortalEntry(language: t.language),
                SectionLabel(t.accountSectionLabel),
                SettingsGroup(
                  child: SettingsTile(
                    icon: Icons.person_outline,
                    title: t.myAccountRowLabel,
                    subtitle: t.myAccountRowSubtitle,
                    onTap: () => _openMyAccount(context),
                  ),
                ),
                const MySubscriptionTile(),
                const SizedBox(height: AppSpacing.xl),
                SectionLabel(t.appearanceSectionLabel),
                BlocBuilder<ThemeCubit, ThemeMode>(
                  builder: (context, mode) => SettingsGroup(
                    child: SettingsTile(
                      icon: Icons.palette_outlined,
                      title: t.themeRowLabel,
                      subtitle: themeModeLabel(mode, t.language),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ThemeSettingsPage(),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                SectionLabel(t.languageSectionLabel),
                SettingsGroup(
                  child: SettingsTile(
                    icon: Icons.translate,
                    title: t.languageRowLabel,
                    subtitle: t.language.label,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LanguageSettingsPage(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                SectionLabel(t.aboutSectionLabel),
                SettingsGroup(
                  child: SettingsTile(
                    icon: Icons.info_outline,
                    title: t.aboutRowLabel,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AboutPage(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Atalho para o portal (/partners) só para quem é professor parceiro ou administrador:
/// o papel vem do servidor (get_my_access); sem rede ou sem papel, nada aparece.
class _PortalEntry extends StatefulWidget {
  const _PortalEntry({required this.language});
  final AppLanguage language;

  @override
  State<_PortalEntry> createState() => _PortalEntryState();
}

class _PortalEntryState extends State<_PortalEntry> with RouteAware {
  bool? _admin; // null = sem acesso ao portal

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<void>) appRouteObserver.subscribe(this, route);
  }

  /// Voltou do portal: a permissão pode ter sido retirada enquanto ele estava aberto.
  @override
  void didPopNext() => _load();

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final me = await Supabase.instance.client.rpc<dynamic>('get_my_access');
      final roles = (me as Map)['roles'] as Map;
      if (!mounted) return;
      setState(
        () => _admin = roles['admin'] == true
            ? true
            : (roles['partner'] == true ? false : null),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final admin = _admin;
    if (admin == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Portal'),
        SettingsGroup(
          child: SettingsTile(
            icon: Icons.dashboard_outlined,
            title: PortalStrings(widget.language).portalName(admin: admin),
            // No app o portal abre por cima do Perfil, com a sessão atual.
            onTap: () => kIsWeb
                ? context.go('/partners')
                : context.push<void>('/partners'),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}
