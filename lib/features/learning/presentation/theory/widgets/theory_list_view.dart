import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';
import 'package:aura/features/learning/l10n/theory_strings.dart';
import 'package:aura/features/learning/presentation/cubit/learning_error_kind.dart';
import 'package:aura/features/learning/presentation/cubit/theory_list_cubit.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_sheet_list.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';

String theoryErrorText(TheoryStrings t, LearningErrorKind kind) =>
    switch (kind) {
      LearningErrorKind.connection => t.listErrorOffline,
      LearningErrorKind.premium => t.premiumRequired,
      LearningErrorKind.server => t.listError,
    };

/// Aba "Teoria" da matéria / seção do tópico: exige um [TheoryListCubit] por
/// BlocProvider acima. [shrinkWrap] para embutir dentro de outra rolagem.
class TheoryListView extends StatelessWidget {
  const TheoryListView({
    required this.onOpen,
    super.key,
    this.groupByTopic = false,
    this.topicTitles = const {},
    this.shrinkWrap = false,
  });

  final ValueChanged<TheorySheetSummary> onOpen;
  final bool groupByTopic;
  final Map<String, String> topicTitles;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    final t = TheoryStrings(context.watch<LocaleCubit>().state);
    final cubit = context.read<TheoryListCubit>();
    return BlocBuilder<TheoryListCubit, TheoryListState>(
      builder: (context, state) => switch (state) {
        TheoryListLoading() => const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: AppAuraLoader.medium()),
        ),
        TheoryListError(:final kind) => TheoryMessage(
          icon: kind == LearningErrorKind.connection
              ? Icons.wifi_off_rounded
              : Icons.error_outline_rounded,
          iconColor: context.colors.error,
          body: theoryErrorText(t, kind),
          actionLabel: kind == LearningErrorKind.premium ? null : t.retry,
          onAction: cubit.load,
        ),
        TheoryListLoaded(:final sheets, :final offlineReason) =>
          TheorySheetList(
            sheets: sheets,
            t: t,
            onOpen: onOpen,
            groupByTopic: groupByTopic,
            topicTitles: topicTitles,
            savedContent: offlineReason != null,
            onRetry: cubit.load,
            shrinkWrap: shrinkWrap,
          ),
      },
    );
  }
}
