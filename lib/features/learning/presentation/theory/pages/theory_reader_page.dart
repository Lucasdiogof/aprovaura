import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/learning/l10n/theory_strings.dart';
import 'package:aura/features/learning/presentation/cubit/theory_reader_cubit.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_list_view.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_reader_view.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_sheet_list.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';

/// Tela da ficha; exige um [TheoryReaderCubit] por BlocProvider acima.
/// Não usa `updateReadProgress` do cubit: abrir/rolar não conclui; o aluno
/// marca "estudada" no botão.
class TheoryReaderPage extends StatelessWidget {
  const TheoryReaderPage({
    required this.onOpenSheet,
    super.key,
    this.onPractice,
    this.memorizeAvailable,
    this.onMemorize,
  });

  /// Anterior/próxima: quem navega cria o cubit do novo slug.
  final ValueChanged<String> onOpenSheet;
  final ValueChanged<String>? onPractice;
  final Future<bool> Function(String nodeId)? memorizeAvailable;
  final void Function(String nodeId, String title)? onMemorize;

  @override
  Widget build(BuildContext context) {
    final t = TheoryStrings(context.watch<LocaleCubit>().state);
    final cubit = context.read<TheoryReaderCubit>();
    return BlocConsumer<TheoryReaderCubit, TheoryReaderState>(
      listenWhen: (a, b) =>
          b is TheoryReaderLoaded &&
          b.actionError != null &&
          (a is! TheoryReaderLoaded || a.actionError != b.actionError),
      listener: (context, _) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.actionFailed))),
      builder: (context, state) => switch (state) {
        TheoryReaderLoaded() => TheoryReaderView(
          sheet: state.sheet,
          t: t,
          savedContent: state.offlineReason != null,
          onToggleFavorite: cubit.toggleFavorite,
          onMarkStudied: cubit.markRead,
          onOpenSheet: onOpenSheet,
          onPractice: onPractice,
          memorizeAvailable: memorizeAvailable,
          onMemorize: onMemorize,
        ),
        _ => Scaffold(
          backgroundColor: context.colors.background,
          body: Column(
            children: [
              const ModernAppBar(title: '', showBackButton: true),
              Expanded(
                child: switch (state) {
                  TheoryReaderError(:final kind) => TheoryMessage(
                    icon: Icons.error_outline_rounded,
                    iconColor: context.colors.error,
                    body: theoryErrorText(t, kind),
                    actionLabel: t.retry,
                    onAction: cubit.load,
                  ),
                  _ => Center(
                    child: Semantics(
                      label: t.loadingSheet,
                      child: const AppAuraLoader.medium(),
                    ),
                  ),
                },
              ),
            ],
          ),
        ),
      },
    );
  }
}
