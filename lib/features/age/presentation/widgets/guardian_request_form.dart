import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/age/domain/age_status.dart';
import 'package:aura/features/age/l10n/age_strings.dart';
import 'package:aura/features/age/presentation/age_cubit.dart';
import 'package:aura/features/age/presentation/widgets/age_layout.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/app_text_field.dart';

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Pedido ao responsável: e-mail, opção separada (e desmarcada) de compartilhar desempenho com o professor,
/// estado "aguardando" com validade e reenvio. Sem conteúdo, anúncio, contagem regressiva ou urgência.
/// Precisa de [AgeCubit] e [AccessCubit] acima na árvore.
class GuardianRequestForm extends StatefulWidget {
  const GuardianRequestForm({
    required this.ownEmail,
    this.fixedWantShare,
    super.key,
  });

  /// E-mail da própria conta: o do responsável não pode ser igual.
  final String? ownEmail;

  /// Quando o pedido é só do compartilhamento com o professor, fixa want_share (sem checkbox).
  final bool? fixedWantShare;

  @override
  State<GuardianRequestForm> createState() => _GuardianRequestFormState();
}

class _GuardianRequestFormState extends State<GuardianRequestForm> {
  final _email = TextEditingController();
  bool _wantShare = false;
  AgeError? _localError;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send(AgeStrings s) async {
    final email = _email.text.trim();
    if (!_emailRe.hasMatch(email)) {
      return setState(() => _localError = AgeError.invalidEmail);
    }
    if (email.toLowerCase() == widget.ownEmail?.trim().toLowerCase()) {
      return setState(() => _localError = AgeError.sameEmail);
    }
    setState(() => _localError = null);
    await context.read<AgeCubit>().requestGuardian(
      email: email,
      wantShare: widget.fixedWantShare ?? _wantShare,
      lang: s.code,
    );
  }

  String _date(DateTime d) {
    final l = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(l.day)}/${two(l.month)}/${l.year} ${two(l.hour)}:${two(l.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = AgeStrings(context.watch<LocaleCubit>().state);
    final request = context.select<AccessCubit, GuardianRequestInfo?>(
      (c) => c.state.age?.request,
    );
    return BlocBuilder<AgeCubit, AgeState>(
      builder: (context, st) {
        final error = _localError ?? st.error;
        final pending = request != null && request.isPending;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (pending && request.expiresAt != null) ...[
              Text(
                s.waiting(_date(request.expiresAt!)),
                key: const Key('guardian-waiting'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
            ] else if (request?.status == 'expired') ...[
              AgeBody(s.expiredRequest),
              const SizedBox(height: 12),
            ],
            AppTextField(
              controller: _email,
              prefixIcon: Icons.mail_outline,
              hintText: s.guardianEmailHint,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              errorText:
                  error == AgeError.invalidEmail || error == AgeError.sameEmail
                  ? s.error(error!)
                  : null,
            ),
            if (widget.fixedWantShare == null)
              CheckboxListTile(
                key: const Key('guardian-want-share'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _wantShare,
                onChanged: (v) => setState(() => _wantShare = v ?? false),
                title: Text(s.wantShareLabel),
              ),
            if (error != null &&
                error != AgeError.invalidEmail &&
                error != AgeError.sameEmail) ...[
              const SizedBox(height: 8),
              Text(
                s.error(error),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (st.sent) ...[const SizedBox(height: 8), AgeBody(s.sentOk)],
            const SizedBox(height: 16),
            AppButton(
              label: pending ? s.resend : s.send,
              isLoading: st.busy,
              onPressed: st.busy ? null : () => _send(s),
            ),
            if (pending || request != null)
              TextButton(
                onPressed: () => context.read<AccessCubit>().refreshAge(),
                child: Text(s.checkAgain),
              ),
          ],
        );
      },
    );
  }
}
