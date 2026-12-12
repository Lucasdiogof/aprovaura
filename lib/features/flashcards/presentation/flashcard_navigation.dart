import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/router/app_router.dart';
import 'package:aura/features/flashcards/data/flashcard_runtime.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/presentation/flashcard_history_page.dart';
import 'package:aura/features/flashcards/presentation/flashcard_hub_cubit.dart';
import 'package:aura/features/flashcards/presentation/flashcard_hub_page.dart';
import 'package:aura/features/flashcards/presentation/flashcard_session_cubit.dart';
import 'package:aura/features/flashcards/presentation/flashcard_session_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Public integration seam. No changes to app_router, Home or theory/trails.
class FlashcardNavigation {
  const FlashcardNavigation._();
  static Future<void> openHub(BuildContext context, {String? category}) async {
    if (openPaywallIfBlocked(context)) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'flashcards'),
        builder: (_) => BlocProvider(
          create: (_) =>
              FlashcardHubCubit(sl<FlashcardRuntime>(), category: category)
                ..load(),
          child: const FlashcardHubPage(),
        ),
      ),
    );
  }

  static Future<void> openSession(
    BuildContext context,
    FlashcardScope scope, {
    String? title,
  }) async {
    if (openPaywallIfBlocked(context)) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'flashcards/session'),
        builder: (_) => BlocProvider(
          create: (_) =>
              FlashcardSessionCubit(sl<FlashcardRuntime>(), scope)..load(),
          child: FlashcardSessionPage(topicTitle: title),
        ),
      ),
    );
  }

  static Future<void> openHistory(BuildContext context) async {
    if (openPaywallIfBlocked(context)) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'flashcards/history'),
        builder: (_) => FlashcardHistoryPage(runtime: sl<FlashcardRuntime>()),
      ),
    );
  }
}
