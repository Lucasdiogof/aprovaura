import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/router/app_route_observer.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/features/auth/domain/entities/app_user.dart';
import 'package:aura/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:aura/features/home/l10n/home_strings.dart';
import 'package:aura/features/home/presentation/cubit/home_shell_cubit.dart';
import 'package:aura/features/home/presentation/cubit/home_shell_state.dart';
import 'package:aura/features/home/presentation/cubit/home_summary_cubit.dart';
import 'package:aura/features/flashcards/data/flashcard_runtime.dart';
import 'package:aura/features/flashcards/presentation/flashcard_hub_cubit.dart';
import 'package:aura/features/flashcards/presentation/flashcard_hub_page.dart';
import 'package:aura/features/home/presentation/pages/home_page.dart';
import 'package:aura/features/learning/presentation/learning_navigation.dart';
import 'package:aura/features/learning/presentation/trails/pages/trails_pages.dart';
import 'package:aura/features/practice/presentation/pages/practice_page.dart';
import 'package:aura/features/profile/domain/repositories/profile_repository.dart';
import 'package:aura/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:aura/features/profile/presentation/pages/profile_page.dart';
import 'package:aura/shared/widgets/active_tab_stack.dart';
import 'package:aura/features/streak/presentation/cubit/streak_cubit.dart';
import 'package:aura/features/xp/presentation/cubit/xp_cubit.dart';
import 'package:aura/shared/widgets/aura_bottom_nav_bar.dart';

class HomeShellPage extends StatefulWidget {
  const HomeShellPage({required this.user, super.key});

  final AppUser user;

  @override
  State<HomeShellPage> createState() => _HomeShellPageState();
}

class _HomeShellPageState extends State<HomeShellPage> with RouteAware {
  final _shellCubit = HomeShellCubit();
  late final _profileCubit = ProfileCubit(sl<ProfileRepository>(), widget.user);
  // Back from the background (maybe on another day): streak and goal may differ.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    sl<StreakCubit>().load();
    sl<XpCubit>().load();
    sl<HomeSummaryCubit>().load();
  }

  void _refresh() {
    sl<StreakCubit>().load();
    sl<HomeSummaryCubit>().refresh();
  }

  // Perfil saiu da barra inferior: agora é o ícone no topo da Home.
  void _openProfile(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: 'profile'),
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _profileCubit),
          // A rota empilhada não enxerga o provider de /home: sem ele "Sair" e
          // "Excluir minha conta" falham.
          BlocProvider.value(value: context.read<AuthCubit>()),
        ],
        child: const ProfilePage(),
      ),
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<void>) appRouteObserver.subscribe(this, route);
  }

  // Fires when a pushed screen (quick practice, review errors, favorites,
  // a catalog activity, a trail) pops back to the shell -- refreshes the
  // streak, daily-goal and pending/favorites counts without needing a real
  // navigation event wired through every one of those screens.
  @override
  void didPopNext() => _refresh();

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    _lifecycle.dispose();
    _shellCubit.close();
    _profileCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = HomeStrings(context.watch<LocaleCubit>().state);
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _shellCubit),
        BlocProvider.value(value: _profileCubit),
        BlocProvider.value(value: sl<HomeSummaryCubit>()),
      ],
      child: BlocBuilder<HomeShellCubit, HomeShellState>(
        builder: (context, shellState) {
          final pages = [
            HomePage(onProfileTap: () => _openProfile(context)),
            const PracticePage(),
            const TrailsListPage(
              onOpenTrail: LearningNavigation.openTrail,
              showBackButton: false,
            ),
            BlocProvider(
              create: (_) => FlashcardHubCubit(sl<FlashcardRuntime>())..load(),
              child: const FlashcardHubPage(showBackButton: false),
            ),
          ];
          return Scaffold(
            // The pill floats over the page instead of pushing it up: its
            // own blur is what lets scrolled content show through.
            extendBody: true,
            body: ActiveTabStack(index: shellState.index, children: pages),
            bottomNavigationBar: AuraBottomNavBar(
              currentIndex: shellState.index,
              onTap: _shellCubit.navigateToTab,
              destinations: [
                AuraNavDestination(
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home_rounded,
                  label: t.navHome,
                ),
                AuraNavDestination(
                  icon: Icons.bolt_outlined,
                  selectedIcon: Icons.bolt_rounded,
                  label: t.navPractice,
                ),
                AuraNavDestination(
                  icon: Icons.route_outlined,
                  selectedIcon: Icons.route_rounded,
                  label: t.navTrails,
                ),
                AuraNavDestination(
                  icon: Icons.style_outlined,
                  selectedIcon: Icons.style_rounded,
                  label: t.navFlashcards,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
