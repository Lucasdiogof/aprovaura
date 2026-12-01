import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/age/domain/age_status.dart';
import 'package:aura/features/essay/l10n/essay_strings.dart';
import 'package:aura/shared/widgets/app_button.dart';

/// Correção por IA recusada pelo gate de idade (not_allowed): explica o motivo e oferece o atalho certo
/// (informar a data ou pedir o responsável). A redação já está salva e a cota não foi consumida (o servidor
/// barra ANTES de cota e envio). [age] == null (sem AccessCubit): só o aviso neutro, sem atalho.
class EssayAiAccessNote extends StatelessWidget {
  const EssayAiAccessNote({
    required this.strings,
    required this.age,
    required this.fallback,
    required this.onInformAge,
    required this.onAskGuardian,
    super.key,
  });

  final EssayStrings strings;
  final AgeStatus? age;

  /// Texto neutro de hoje (usado quando não há atalho aplicável).
  final String fallback;
  final VoidCallback onInformAge;
  final VoidCallback onAskGuardian;

  @override
  Widget build(BuildContext context) {
    final a = age;
    final String body;
    final String? actionLabel;
    final VoidCallback? action;
    if (a != null && a.dateRequired) {
      body = strings.aiAgeUnknownBody;
      actionLabel = strings.aiAgeInformAction;
      action = onInformAge;
    } else if (a != null && a.minor && a.request?.isPending == true) {
      body = strings.aiGuardianPendingBody;
      actionLabel = null;
      action = null;
    } else if (a != null && a.minor) {
      body = strings.aiGuardianBody;
      actionLabel = strings.aiGuardianAction;
      action = onAskGuardian;
    } else {
      body = fallback;
      actionLabel = null;
      action = null;
    }
    final tone = context.colors.textSecondary;
    return Column(
      key: const Key('essay-ai-access-note'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: tone.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: tone.withValues(alpha: 0.24)),
          ),
          child: Text(body, style: TextStyle(fontSize: 13.5, height: 1.4, color: tone)),
        ),
        if (actionLabel != null && action != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppButton(label: actionLabel, onPressed: action),
        ],
      ],
    );
  }
}
