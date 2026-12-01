import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/age/l10n/age_strings.dart';
import 'package:aura/features/age/presentation/pages/guardian_request_page.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';

/// Minha conta: situação das autorizações do responsável. Só aparece para menores de 18 (e quando o
/// AccessCubit existe); para os demais não ocupa espaço.
class GuardianAccountSection extends StatelessWidget {
  const GuardianAccountSection({super.key});

  @override
  Widget build(BuildContext context) {
    if (!sl.isRegistered<AccessCubit>()) return const SizedBox.shrink();
    final s = AgeStrings(context.watch<LocaleCubit>().state);
    final c = context.colors;
    return BlocBuilder<AccessCubit, AccessState>(
      bloc: sl<AccessCubit>(),
      buildWhen: (a, b) => a.age != b.age,
      builder: (context, st) {
        final age = st.age;
        if (age == null || !age.minor) return const SizedBox.shrink();
        final pending = age.request?.isPending == true;
        Widget row(String label, bool needed, bool granted, {Widget? action}) {
          if (!needed) return const SizedBox.shrink();
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            subtitle: Text(
              granted ? s.granted : (pending ? s.pending : s.notGranted),
              style: TextStyle(color: c.textSecondary),
            ),
            trailing: granted ? null : action,
          );
        }

        return Container(
          key: const Key('guardian-account-section'),
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.accountTitle,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              row(s.useScope, age.needsUse, age.useGranted),
              row(
                s.shareScope,
                age.needsShare,
                age.shareGranted,
                action: TextButton(
                  onPressed: () => showGuardianRequestSheet(
                    context,
                    ownEmail: sl<AuthRepository>().currentUser?.email,
                  ),
                  child: Text(s.askGuardian),
                ),
              ),
              // Separada de uso e de compartilhamento: mesmo pedido/e-mail, a página do responsável mostra a caixa da IA.
              row(
                s.aiScope,
                age.needsAi,
                age.aiGranted,
                action: TextButton(
                  key: const Key('guardian-ask-ai'),
                  onPressed: () => showGuardianRequestSheet(
                    context,
                    ownEmail: sl<AuthRepository>().currentUser?.email,
                    wantShare: false,
                    intro: s.aiGuardianIntro,
                  ),
                  child: Text(s.askGuardian),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
