import 'dart:async';

import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_summary.dart';
import 'package:aura/features/flashcards/l10n/flashcard_strings.dart';
import 'package:aura/features/flashcards/presentation/flashcard_hub_cubit.dart';
import 'package:aura/features/flashcards/presentation/flashcard_navigation.dart';
import 'package:aura/features/flashcards/presentation/flashcard_widgets.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Escolha de conteúdo -> preparação -> sessão. Um só caminho para matéria,
/// tópico e "Estudar matéria".
class FlashcardStart {
  const FlashcardStart._();

  static bool _sameTarget(FlashcardScope a, FlashcardScope b) =>
      a.nodeId == b.nodeId &&
      a.subject == b.subject &&
      a.category == b.category;

  static Future<void> run(
    BuildContext context,
    FlashcardHubCubit hub, {
    required FlashcardScope base,
    required String title,
    String? subtitle,
  }) async {
    final t = FlashcardStrings(context.read<LocaleCubit>().state);
    final resume = hub.state.resumeScope;
    FlashcardScope? scope;
    if (resume != null && _sameTarget(resume, base)) {
      scope = resume;
    } else {
      final prefs = hub.state.prefs;
      unawaited(
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => PopScope(
            canPop: false,
            child: Center(
              child: Semantics(
                label: t.loading,
                child: const AppAuraLoader.medium(),
              ),
            ),
          ),
        ),
      );
      final probe = await hub.availability(base);
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      final a = probe is Success<FlashcardAvailability> ? probe.data : null;
      if (a != null &&
          !a.isEmpty &&
          (a.dueNow == 0 || a.newNow == 0) &&
          a.recommended <= 5) {
        scope = _scope(base, prefs, 'mixed', a.recommended);
      } else {
        scope = await showModalBottomSheet<FlashcardScope>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          backgroundColor: context.colors.surface,
          builder: (_) => BlocProvider.value(
            value: hub,
            child: _SetupSheet(base: base, title: title, probe: probe),
          ),
        );
        if (scope == null) return;
        await hub.savePrefs(
          prefs.copyWith(
            limit: scope.limit.clamp(5, 100),
            mode: _prefMode(scope),
          ),
        );
      }
    }
    if (!context.mounted) return;
    final pending = hub.state.resumeScope;
    if (pending != null && !_sameTarget(pending, scope)) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(t.newSession),
          content: Text(t.replaceSession),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(t.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(t.start),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
    }
    await FlashcardNavigation.openSession(
      context,
      scope,
      title: title,
      subtitle: subtitle,
      topics: {for (final r in hub.state.rows) r.nodeId: r.nodeTitle},
    );
    if (!hub.isClosed) await hub.load(silent: true);
  }

  static String _prefMode(FlashcardScope s) =>
      s.mode == 'due' || s.mode == 'new' ? s.mode : 'mixed';

  static FlashcardScope _scope(
    FlashcardScope base,
    FlashcardPrefs prefs,
    String mode,
    int limit,
  ) => FlashcardScope(
    nodeId: base.nodeId,
    subject: base.subject,
    category: base.category,
    limit: limit,
    newLimit: mode == 'due' ? 0 : prefs.newLimit,
    mode: mode,
  );
}

class _SetupSheet extends StatefulWidget {
  const _SetupSheet({
    required this.base,
    required this.title,
    required this.probe,
  });
  final FlashcardScope base;
  final String title;
  final Result<FlashcardAvailability> probe;

  @override
  State<_SetupSheet> createState() => _SetupSheetState();
}

class _SetupSheetState extends State<_SetupSheet> {
  late String _mode;
  int _qty = 20;

  FlashcardAvailability? get _a => switch (widget.probe) {
    Success(:final data) => data,
    _ => null,
  };

  int _max(String mode) {
    final a = _a!;
    return switch (mode) {
      'new' => a.newNow,
      'due' => a.dueNow,
      _ => a.recommended,
    };
  }

  @override
  void initState() {
    super.initState();
    final a = _a;
    if (a == null || a.isEmpty) return;
    final prefs = context.read<FlashcardHubCubit>().state.prefs;
    final both = a.dueNow > 0 && a.newNow > 0;
    _mode = both && _max(prefs.mode) > 0 ? prefs.mode : 'mixed';
    _qty = prefs.limit.clamp(1, _max(_mode));
  }

  @override
  Widget build(BuildContext context) {
    final t = FlashcardStrings(context.watch<LocaleCubit>().state);
    final hub = context.read<FlashcardHubCubit>();
    final c = context.colors;
    final a = _a;
    Widget body;
    if (a == null) {
      final failure = (widget.probe as Error<FlashcardAvailability>).failure;
      body = failure is PremiumRequiredFailure
          ? FcMessage(
              scrollable: false,
              icon: Icons.lock_outline_rounded,
              title: t.restrictedTitle,
              body: t.restrictedBody,
              action: t.seePlans,
              onAction: () {
                Navigator.of(context).pop();
                unawaited(context.push('/assinatura'));
              },
            )
          : FcMessage(
              scrollable: false,
              icon: Icons.cloud_off_rounded,
              title: t.commErrorTitle,
              body: t.commErrorBody,
              action: t.close,
              onAction: () => Navigator.of(context).pop(),
            );
    } else if (a.isEmpty) {
      final reason = a.reason;
      final canRaise =
          reason == FlashcardEmptyReason.dailyLimit &&
          hub.state.prefs.newLimit < FlashcardPrefs.newRange.max;
      body = FcMessage(
        scrollable: false,
        icon: reason == FlashcardEmptyReason.dailyLimit
            ? Icons.hourglass_bottom_rounded
            : reason == FlashcardEmptyReason.noCards
            ? Icons.inbox_outlined
            : Icons.check_circle_outline_rounded,
        title: t.emptyTitle(reason),
        body: t.emptyBody(reason, fresh: a.newAvailable),
        action: canRaise ? t.raiseLimit : t.close,
        onAction: canRaise
            ? () async {
                final p = hub.state.prefs;
                await hub.savePrefs(p.copyWith(newLimit: p.newLimit + 10));
                if (!context.mounted) return;
                Navigator.of(context).pop();
                unawaited(
                  FlashcardStart.run(
                    context,
                    hub,
                    base: widget.base,
                    title: widget.title,
                  ),
                );
              }
            : () => Navigator.of(context).pop(),
        secondary: canRaise ? t.close : null,
        onSecondary: () => Navigator.of(context).pop(),
      );
    } else {
      final both = a.dueNow > 0 && a.newNow > 0;
      final max = _max(_mode);
      final step = max <= 5 ? 0 : 5;
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            t.cardsReady(a.recommended),
            style: TextStyle(color: c.textSecondary),
          ),
          if (both) ...[
            const SizedBox(height: 16),
            _ModeTile(
              selected: _mode == 'mixed',
              title: t.recommended,
              subtitle: t.recommendedDesc(a.dueNow, a.newNow),
              onTap: () => _pick('mixed'),
            ),
            _ModeTile(
              selected: _mode == 'new',
              title: t.learnNew,
              subtitle: t.cardsReady(a.newNow),
              onTap: () => _pick('new'),
            ),
            _ModeTile(
              selected: _mode == 'due',
              title: t.reviewMode,
              subtitle: t.cardsReady(a.dueNow),
              onTap: () => _pick('due'),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  t.quantity,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
              ),
              if (step > 0)
                IconButton(
                  tooltip: '-5',
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: _qty > 5
                      ? () => setState(() => _qty = (_qty - step).clamp(5, max))
                      : null,
                ),
              Text(
                t.cardsN(_qty.clamp(1, max)),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              if (step > 0)
                IconButton(
                  tooltip: '+5',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: _qty < max
                      ? () => setState(() => _qty = (_qty + step).clamp(5, max))
                      : null,
                ),
            ],
          ),
          const SizedBox(height: 12),
          AppButton(
            label: t.start,
            onPressed: () => Navigator.of(context).pop(
              FlashcardStart._scope(
                widget.base,
                hub.state.prefs,
                _mode,
                _qty.clamp(1, max),
              ),
            ),
          ),
        ],
      );
    }
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: body,
      ),
    );
  }

  void _pick(String mode) => setState(() {
    _mode = mode;
    _qty = _qty.clamp(1, _max(mode));
  });
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final bool selected;
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected
              ? c.primary.withValues(alpha: 0.08)
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            side: BorderSide(
              color: selected ? c.primary : c.border,
              width: selected ? 1.5 : 1,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: selected ? c.primary : c.textHint,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 13,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
