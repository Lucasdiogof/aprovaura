import 'dart:async';

import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/onboarding/l10n/onboarding_strings.dart';
import 'package:aura/features/profile/domain/repositories/profile_repository.dart';
import 'package:aura/features/profile/l10n/profile_strings.dart';
import 'package:aura/features/profile/presentation/cubit/username_check_cubit.dart';
import 'package:aura/features/profile/presentation/cubit/username_check_state.dart';
import 'package:aura/shared/l10n/username_strings.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/app_info_bottom_sheet.dart';
import 'package:aura/shared/widgets/app_text_field.dart';
import 'package:aura/shared/widgets/username_status_indicator.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Primeiro passo do onboarding de quem entrou por Google/Apple: nome (pré-preenchido com o que o provedor
/// informou, editável; a Apple só entrega o nome na primeira autorização) e nome de usuário, com a mesma
/// verificação de disponibilidade do cadastro por e-mail. Nada é gravado antes de a pessoa confirmar.
class SocialProfileStep extends StatefulWidget {
  const SocialProfileStep({required this.suggestedName, required this.onDone, super.key});

  final String? suggestedName;
  final VoidCallback onDone;

  @override
  State<SocialProfileStep> createState() => _SocialProfileStepState();
}

class _SocialProfileStepState extends State<SocialProfileStep> {
  late final _name = TextEditingController(text: widget.suggestedName ?? '');
  final _username = TextEditingController();
  late final _check = UsernameCheckCubit(isAvailable: (u) => sl<ProfileRepository>().isUsernameAvailable(u));
  late final StreamSubscription<UsernameCheckState> _sub;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _sub = _check.stream.listen((_) => setState(() {}));
    _username.addListener(() {
      _check.changed(_username.text);
      setState(() {});
    });
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    unawaited(_sub.cancel());
    _check.close();
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  bool get _canContinue => !_saving && _name.text.trim().isNotEmpty && _check.state.confirms(_username.text.trim());

  Future<void> _save() async {
    if (!_canContinue) return;
    setState(() => _saving = true);
    final result = await sl<ProfileRepository>().updateProfile(name: _name.text.trim(), username: _username.text.trim());
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Success():
        widget.onDone();
      case Error(failure: UsernameTakenFailure()):
        _check.markTaken(_username.text.trim());
      case Error(:final failure):
        await AppInfoBottomSheet.showError(context, description: failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    final p = ProfileStrings(language);
    final u = UsernameStrings(language);
    String pick(String pt, String en, String es) => switch (language) {
      AppLanguage.portuguese => pt,
      AppLanguage.english => en,
      AppLanguage.spanish => es,
    };
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  pick('Como devemos te chamar?', 'What should we call you?', '¿Cómo debemos llamarte?'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  pick(
                    'Confira seu nome e escolha um nome de usuário. Você pode mudar depois em Minha conta.',
                    'Check your name and choose a username. You can change them later in My account.',
                    'Revisa tu nombre y elige un nombre de usuario. Puedes cambiarlos después en Mi cuenta.',
                  ),
                  style: TextStyle(color: context.colors.textSecondary),
                ),
                const SizedBox(height: 24),
                AppTextField(controller: _name, prefixIcon: Icons.person_outline, hintText: p.nameHint),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _username,
                  prefixIcon: Icons.alternate_email,
                  hintText: p.usernameHint,
                  autofillHints: const [AutofillHints.username],
                  errorText: _username.text.isEmpty ? null : u.errorFor(_username.text, _check.state, submitted: true),
                  suffixIcon: UsernameStatusIndicator(check: _check.state, value: _username.text, availableLabel: u.available),
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: OnboardingStrings(language).continueButton,
                  isLoading: _saving,
                  onPressed: _canContinue ? _save : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
