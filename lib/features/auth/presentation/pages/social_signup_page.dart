import 'dart:async';
import 'dart:math';

import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/auth/domain/entities/legal_document.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/features/auth/l10n/email_verification_strings.dart';
import 'package:aura/features/auth/presentation/widgets/register_extras.dart';
import 'package:aura/features/intro/data/intro_store.dart';
import 'package:aura/features/partners/domain/entities/partner.dart';
import 'package:aura/features/partners/domain/repositories/partners_repository.dart';
import 'package:aura/features/partners/presentation/cubit/partner_picker_cubit.dart';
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
import 'package:shared_preferences/shared_preferences.dart';

/// Faixas aceitas pelo servidor (set_my_age_band / complete_social_signup).
const _ageBands = ['under_13', '13_15', '16_17', 'adult'];

/// Cadastro de quem entrou por Google/Apple. Autenticar não é cadastrar: enquanto o servidor marcar a conta como
/// pendente, o roteador só deixa esta tela (e a política) acessíveis. Pede o mesmo que o cadastro por e-mail:
/// nome (sugerido pelo provedor, editável), nome de usuário (sugerido, único, editável), faixa etária, professor
/// opcional (pré-selecionado pelo link de indicação) e aceite dos documentos vigentes. Nada é gravado até a pessoa
/// confirmar; o servidor revalida tudo e grava em bloco.
class SocialSignupPage extends StatefulWidget {
  const SocialSignupPage({super.key});

  @override
  State<SocialSignupPage> createState() => _SocialSignupPageState();
}

class _SocialSignupPageState extends State<SocialSignupPage> {
  late final _name = TextEditingController(text: sl<AuthRepository>().suggestedDisplayName ?? '');
  final _username = TextEditingController();
  late final _check = UsernameCheckCubit(isAvailable: (u) => sl<ProfileRepository>().isUsernameAvailable(u));
  final _picker = PartnerPickerCubit(sl<PartnersRepository>());
  late final StreamSubscription<UsernameCheckState> _sub;
  List<LegalDocument> _docs = const [];
  bool _legalAccepted = false;
  bool _legalLoading = true;
  bool _legalFailed = false;
  bool _submitted = false;
  bool _saving = false;
  String? _ageBand;

  @override
  void initState() {
    super.initState();
    _sub = _check.stream.listen((_) => setState(() {}));
    _username.addListener(() {
      _check.changed(_username.text);
      setState(() {});
    });
    _name.addListener(() => setState(() {}));
    _picker.load();
    unawaited(_applyReferral());
    unawaited(_loadLegal());
    unawaited(_suggestUsername());
  }

  @override
  void dispose() {
    unawaited(_sub.cancel());
    _check.close();
    _picker.close();
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _loadLegal() async {
    setState(() {
      _legalLoading = true;
      _legalFailed = false;
    });
    final config = await sl<AuthRepository>().publicConfig();
    if (!mounted) return;
    setState(() {
      _legalLoading = false;
      _legalFailed = config == null;
      _docs = config?.legal ?? const [];
    });
  }

  /// O código do link (?ref=) fica guardado no aparelho até o cadastro ser concluído; aqui só pré-seleciona
  /// o professor (a pessoa pode trocar ou remover). Código inválido é descartado; falha de rede mantém o código.
  Future<void> _applyReferral() async {
    final prefs = sl<SharedPreferences>();
    final code = prefs.getString(kReferralKey);
    if (code == null) return;
    final r = await sl<PartnersRepository>().resolveCode(code);
    if (!mounted) return;
    if (r case Success(:final data) when data != null) {
      _picker.select(data);
    } else if (r is! Error) {
      await prefs.remove(kReferralKey);
    }
  }

  /// Sugestão válida ([A-Za-z0-9._], 3 a 20) e livre; só preenche se a pessoa ainda não digitou nada.
  Future<void> _suggestUsername() async {
    final auth = sl<AuthRepository>();
    final email = auth.currentUser?.email ?? '';
    final seed = (auth.suggestedDisplayName ?? '').isNotEmpty ? auth.suggestedDisplayName! : email.split('@').first;
    final base = suggestUsernameBase(seed);
    final profiles = sl<ProfileRepository>();
    final rnd = Random();
    for (var i = 0; i < 6; i++) {
      final candidate = i == 0 ? base : '${base.substring(0, min(base.length, 16))}${10 + rnd.nextInt(990)}';
      final free = await profiles.isUsernameAvailable(candidate);
      if (!mounted || _username.text.isNotEmpty) return;
      if (free case Success(data: true)) {
        _username.text = candidate;
        return;
      }
    }
  }

  bool get _legalOk => !_legalLoading && !_legalFailed && (_docs.isEmpty || _legalAccepted);
  bool get _canSubmit =>
      !_saving &&
      _name.text.trim().isNotEmpty &&
      _check.state.confirms(_username.text.trim()) &&
      _ageBand != null &&
      _legalOk;

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!_canSubmit) return;
    setState(() => _saving = true);
    final auth = sl<AuthRepository>();
    final uid = auth.currentUser?.id;
    final result = await auth.completeSocialSignup(
      name: _name.text.trim(),
      username: _username.text.trim(),
      ageBand: _ageBand!,
      legalAccept: {for (final d in _docs) d.kind: d.version},
      referralPartnerId: _picker.state.selected?.id,
    );
    if (!mounted) return;
    switch (result) {
      case Success():
        final prefs = sl<SharedPreferences>();
        await prefs.remove(kReferralKey);
        // Conta nova: o onboarding de estudo vem logo depois (o roteador decide por este marcador).
        if (uid != null) await IntroStore(prefs).markSetupPending(uid);
        await sl<AccessCubit>().refresh(force: true);
      case Error(failure: UsernameTakenFailure()):
        setState(() => _saving = false);
        _check.markTaken(_username.text.trim());
      case Error(:final failure):
        setState(() => _saving = false);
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
    final ageLabels = {
      'under_13': pick('Menos de 13 anos', 'Under 13', 'Menos de 13 años'),
      '13_15': pick('13 a 15 anos', '13 to 15', '13 a 15 años'),
      '16_17': pick('16 a 17 anos', '16 to 17', '16 a 17 años'),
      'adult': pick('18 anos ou mais', '18 or older', '18 años o más'),
    };
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    pick('Complete seu cadastro', 'Finish your sign-up', 'Completa tu registro'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pick(
                      'Sua conta foi autenticada, mas o cadastro só termina depois destes dados. Você pode mudar nome e usuário depois em Minha conta.',
                      'You are signed in, but the sign-up only ends after these details. You can change your name and username later in My account.',
                      'Tu cuenta fue autenticada, pero el registro solo termina con estos datos. Puedes cambiar nombre y usuario después en Mi cuenta.',
                    ),
                    style: TextStyle(color: context.colors.textSecondary),
                  ),
                  const SizedBox(height: 24),
                  AppTextField(
                    controller: _name,
                    prefixIcon: Icons.person_outline,
                    hintText: p.nameHint,
                    errorText: _submitted && _name.text.trim().isEmpty ? p.nameHint : null,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _username,
                    prefixIcon: Icons.alternate_email,
                    hintText: p.usernameHint,
                    autofillHints: const [AutofillHints.username],
                    errorText: _username.text.isEmpty
                        ? (_submitted ? p.usernameHint : null)
                        : u.errorFor(_username.text, _check.state, submitted: true),
                    suffixIcon: UsernameStatusIndicator(
                      check: _check.state,
                      value: _username.text,
                      availableLabel: u.available,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    pick('Faixa etária', 'Age range', 'Rango de edad'),
                    style: TextStyle(fontWeight: FontWeight.w600, color: context.colors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final band in _ageBands)
                        ChoiceChip(
                          label: Text(ageLabels[band]!),
                          selected: _ageBand == band,
                          onSelected: (_) => setState(() => _ageBand = band),
                        ),
                    ],
                  ),
                  if (_submitted && _ageBand == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        pick('Escolha uma faixa etária.', 'Choose an age range.', 'Elige un rango de edad.'),
                        style: TextStyle(color: context.colors.error, fontSize: 12.5),
                      ),
                    ),
                  const SizedBox(height: 20),
                  RegisterExtras(
                    strings: EmailVerificationStrings(language),
                    picker: _picker,
                    legalDocs: _docs,
                    legalAccepted: _legalAccepted,
                    onLegalChanged: (v) => setState(() => _legalAccepted = v),
                    showLegalError: _submitted,
                    legalFailed: _legalFailed,
                    onRetryLegal: _loadLegal,
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    label: pick('Concluir cadastro', 'Finish sign-up', 'Terminar registro'),
                    isLoading: _saving,
                    onPressed: _saving ? null : _save,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _saving ? null : () => unawaited(sl<AuthRepository>().signOut()),
                    child: Text(pick('Sair', 'Sign out', 'Salir')),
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

/// Base de usuário válida a partir de um nome ou do começo do e-mail: minúsculas, sem acento, só [a-z0-9._],
/// entre 3 e 16 caracteres (sobram 4 para sufixo numérico dentro do limite de 20).
String suggestUsernameBase(String seed) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const to = 'aaaaaeeeeiiiiooooouuuucn';
  final buffer = StringBuffer();
  for (final r in seed.toLowerCase().runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    buffer.write(i >= 0 ? to[i] : ch);
  }
  var out = buffer.toString().replaceAll(RegExp(r'[^a-z0-9._]+'), '.').replaceAll(RegExp(r'\.{2,}'), '.');
  out = out.replaceAll(RegExp(r'^\.+|\.+$'), '');
  if (out.length > 16) out = out.substring(0, 16).replaceAll(RegExp(r'\.+$'), '');
  while (out.length < 3) {
    out += '${Random().nextInt(10)}';
  }
  return out;
}
