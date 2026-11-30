import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/router/app_router.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/features/auth/l10n/auth_strings.dart';
import 'package:aura/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:aura/features/auth/presentation/cubit/auth_state.dart';
import 'package:aura/features/auth/presentation/cubit/login_form_cubit.dart';
import 'package:aura/features/auth/presentation/cubit/login_form_state.dart';
import 'package:aura/features/auth/presentation/widgets/auth_header.dart';
import 'package:aura/features/auth/presentation/widgets/auth_card.dart';
import 'package:aura/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:aura/features/auth/presentation/widgets/auth_switch_prompt.dart';
import 'package:aura/features/auth/presentation/widgets/forgot_password_sheet.dart';
import 'package:aura/features/auth/presentation/widgets/login_form.dart';
import 'package:aura/features/auth/presentation/widgets/social_sign_in_buttons.dart';
import 'package:aura/shared/utils/validators.dart';
import 'package:aura/shared/widgets/app_info_bottom_sheet.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with WidgetsBindingObserver {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formCubit = LoginFormCubit();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _emailController.addListener(_formCubit.notifyFieldChanged);
    _passwordController.addListener(_formCubit.notifyFieldChanged);
    _resumePendingConfirmation();
  }

  // A sign-up whose e-mail confirmation was interrupted (app closed) goes
  // straight back to the code screen.
  Future<void> _resumePendingConfirmation() async {
    final pending = await sl<AuthRepository>().pendingSignup();
    if (pending == null || !mounted) return;
    unawaited(context.push('/confirmar-email', extra: (pending.email, false)));
  }

  // A pessoa fechou o navegador do provedor sem concluir: destrava o botão (com uma
  // folga para o deep link de retorno, que chega logo depois do app voltar).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final cubit = context.read<AuthCubit>();
    Future<void>.delayed(const Duration(seconds: 3), cubit.cancelBrowserWait);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _emailController.removeListener(_formCubit.notifyFieldChanged);
    _passwordController.removeListener(_formCubit.notifyFieldChanged);
    _emailController.dispose();
    _passwordController.dispose();
    _formCubit.close();
    super.dispose();
  }

  // Validated as the person types: an empty field shows nothing (unless a
  // submit was attempted from the keyboard), a filled one shows what is
  // wrong right away, and the message goes as soon as it is right.
  String? _emailError(bool submitted, AuthStrings t) {
    final value = _emailController.text;
    if (value.trim().isEmpty) {
      return submitted ? t.emailRequired : null;
    }
    return isValidEmail(value) ? null : t.emailInvalid;
  }

  String? _passwordError(bool submitted, AuthStrings t) {
    if (!submitted) return null;
    return isPasswordProvided(_passwordController.text)
        ? null
        : t.passwordRequired;
  }

  bool get _isComplete =>
      isValidEmail(_emailController.text) &&
      isPasswordProvided(_passwordController.text);

  void _submit() {
    _formCubit.markSubmitted();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (!isValidEmail(email) || !isPasswordProvided(password)) return;
    context.read<AuthCubit>().signIn(email: email, password: password);
  }

  void _forgotPassword() => ForgotPasswordSheet.show(
    context,
    initialEmail: _emailController.text.trim(),
  );

  void _createAccount() => context.push('/cadastro');

  bool _fromPortal(BuildContext context) =>
      isPortalPath(GoRouterState.of(context).uri.queryParameters['next']);

  @override
  Widget build(BuildContext context) {
    final t = AuthStrings(context.watch<LocaleCubit>().state);
    return BlocProvider.value(
      value: _formCubit,
      child: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          switch (state) {
            case AuthSuccess():
              // Vindo do portal (/partners), volta para lá; senão, o app.
              final next = GoRouterState.of(
                context,
              ).uri.queryParameters['next'];
              context.go(isPortalPath(next) ? next! : '/home');
            // Account exists but the e-mail was never confirmed: resume.
            case AuthEmailConfirmationRequired(:final email):
              context.push('/confirmar-email', extra: (email, false));
            case AuthError(:final message, :final isInvalidCredentials):
              if (isInvalidCredentials) {
                AppInfoBottomSheet.showError(
                  context,
                  title: t.accountNotFoundTitle,
                  description: t.accountNotFoundDescription,
                  // O portal (/partners) é só para contas convidadas: sem atalho de cadastro.
                  secondaryActionLabel: _fromPortal(context)
                      ? null
                      : t.createAccountAction,
                  onSecondaryAction: _fromPortal(context)
                      ? null
                      : _createAccount,
                );
              } else {
                AppInfoBottomSheet.showError(context, description: message);
              }
            case AuthLoading():
            case AuthInitial():
              break;
          }
        },
        builder: (context, authState) {
          final isSigningIn = authState is AuthLoading;
          return BlocBuilder<LoginFormCubit, LoginFormState>(
            builder: (context, formState) {
              return AuthScaffold(
                // Login is normally the app's front door: the button (and
                // only the button -- its row is always there) shows only
                // when something is really under it.
                showBackButton: Navigator.of(context).canPop(),
                children: [
                  AuthHeader(
                    layout: LoginForm.layout,
                    subtitle: _fromPortal(context)
                        ? t.partnerSignInSubtitle
                        : t.signInSubtitle,
                  ),
                  AuthCard(
                    layout: LoginForm.layout,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LoginForm(
                          strings: t,
                          emailController: _emailController,
                          emailError: _emailError(formState.submitted, t),
                          passwordController: _passwordController,
                          passwordError: _passwordError(formState.submitted, t),
                          obscurePassword: formState.obscurePassword,
                          onToggleObscure: _formCubit.toggleObscurePassword,
                          onSubmit: _submit,
                          onForgotPassword: _forgotPassword,
                          canSubmit: !isSigningIn && _isComplete,
                          isLoading: isSigningIn,
                        ),
                        const SizedBox(height: 18),
                        SocialSignInButtons(
                          strings: t,
                          layout: LoginForm.layout,
                          onPressed: isSigningIn
                              ? null
                              : (provider) =>
                                    context.read<AuthCubit>().signInSocial(
                                      provider,
                                      next: _fromPortal(context)
                                          ? GoRouterState.of(
                                              context,
                                            ).uri.queryParameters['next']
                                          : null,
                                    ),
                        ),
                      ],
                    ),
                  ),
                  if (!_fromPortal(context)) ...[
                    SizedBox(height: LoginForm.layout.cardToPrompt),
                    AuthSwitchPrompt(
                      question: t.createAccountQuestion,
                      action: t.createAccountAction,
                      onTap: _createAccount,
                    ),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }
}
