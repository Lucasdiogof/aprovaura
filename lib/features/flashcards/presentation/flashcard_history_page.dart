import 'dart:async';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/flashcards/data/flashcard_runtime.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:aura/features/flashcards/l10n/flashcard_strings.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/shared/widgets/content_width.dart';

class FlashcardHistoryPage extends StatefulWidget {
  const FlashcardHistoryPage({required this.runtime, super.key});
  final FlashcardRuntime runtime;
  @override
  State<FlashcardHistoryPage> createState() => _FlashcardHistoryPageState();
}

class _FlashcardHistoryPageState extends State<FlashcardHistoryPage> {
  final _rows = <Map<String, dynamic>>[];
  bool _busy = false, _more = true, _revoked = false;
  Failure? _failure;
  late final String? _owner;
  late final StreamSubscription<String?> _account;
  late final StreamSubscription<AccessState> _access;

  @override
  void initState() {
    super.initState();
    _owner = widget.runtime.repository.userId;
    _account = widget.runtime.repository.accountChanges.listen((uid) {
      if (uid != _owner) _invalidate();
    });
    _access = widget.runtime.access.stream.listen((s) {
      if (!_busy &&
          !s.loading &&
          _owner != null &&
          !widget.runtime.allowed(_owner))
        _invalidate();
    });
    unawaited(_load());
  }

  void _invalidate() {
    if (!mounted) return;
    setState(() {
      _revoked = true;
      _rows.clear();
      _more = false;
      _failure = PremiumRequiredFailure();
    });
  }

  Future<void> _load() async {
    if (_busy || !_more || _revoked || _owner == null) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      if (!await widget.runtime.authorize(_owner)) {
        _invalidate();
        return;
      }
      final last = _rows.lastOrNull;
      final result = await widget.runtime.repository.history(
        before: last == null
            ? null
            : DateTime.parse(last['reviewed_at'] as String),
        beforeId: last?['id'] as String?,
        limit: 50,
      );
      if (!mounted || _revoked || widget.runtime.repository.userId != _owner)
        return;
      if (!widget.runtime.allowed(_owner)) {
        _invalidate();
        return;
      }
      setState(() {
        switch (result) {
          case Success(:final data):
            _rows.addAll(data);
            _more = data.length == 50;
          case Error(:final failure):
            _failure = failure;
        }
      });
    } catch (_) {
      if (mounted && !_revoked) setState(() => _failure = UnexpectedFailure());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    unawaited(_account.cancel());
    unawaited(_access.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = FlashcardStrings(context.watch<LocaleCubit>().state);
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Column(
        children: [
          ModernAppBar(title: t.history, showBackButton: true),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageHorizontal,
                vertical: 16,
              ),
              itemCount: _rows.length + 1,
              itemBuilder: (ctx, i) {
                if (i < _rows.length) {
                  final r = _rows[i],
                      at = DateTime.parse(
                        _rows[i]['reviewed_at'] as String,
                      ).toLocal();
                  final date = MaterialLocalizations.of(
                    context,
                  ).formatMediumDate(at);
                  final time = MaterialLocalizations.of(
                    context,
                  ).formatTimeOfDay(TimeOfDay.fromDateTime(at));
                  return ListTile(
                    title: Text(
                      t.grade(FlashcardGrade.values[(r['grade'] as int) - 1]),
                    ),
                    subtitle: Text('$date · $time'),
                    leading: const Icon(Icons.history),
                  );
                }
                if (_busy) return const Center(child: AppAuraLoader.medium());
                return Column(
                  children: [
                    if (_failure != null) Text(_failure!.message),
                    if (_rows.isEmpty && _failure == null && !_more)
                      Text(t.noHistory),
                    if (_more && !_revoked)
                      AppActionWidth(
                        child: AppButton(
                          label: _failure == null ? t.more : t.retry,
                          onPressed: _load,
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
