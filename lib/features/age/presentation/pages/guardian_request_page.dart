import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/age/l10n/age_strings.dart';
import 'package:aura/features/age/presentation/age_cubit.dart';
import 'package:aura/features/age/presentation/widgets/age_layout.dart';
import 'package:aura/features/age/presentation/widgets/guardian_request_form.dart';

/// Gate `guardianRequired`: o uso depende de um responsável. Só o pedido, a política e "sair".
class GuardianRequestPage extends StatelessWidget {
  const GuardianRequestPage({
    required this.ownEmail,
    required this.onSignOut,
    super.key,
  });
  final String? ownEmail;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final s = AgeStrings(context.watch<LocaleCubit>().state);
    return AgeLayout(
      title: s.requestTitle,
      children: [
        AgeBody(s.requestIntro),
        const SizedBox(height: 20),
        GuardianRequestForm(ownEmail: ownEmail),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => context.push('/privacidade'),
          child: Text(s.privacy),
        ),
        TextButton(onPressed: onSignOut, child: Text(s.signOut)),
      ],
    );
  }
}

/// Pedido avulso (ex.: compartilhar desempenho com o professor) numa folha, fora do gate.
Future<void> showGuardianRequestSheet(
  BuildContext context, {
  required String? ownEmail,
  bool wantShare = true,
  String? intro,
}) {
  final s = AgeStrings(context.read<LocaleCubit>().state);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => BlocProvider(
      create: (_) => sl<AgeCubit>(),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          24 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.requestTitle, style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 8),
              AgeBody(intro ?? s.shareIntro),
              const SizedBox(height: 16),
              GuardianRequestForm(
                ownEmail: ownEmail,
                fixedWantShare: wantShare,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
