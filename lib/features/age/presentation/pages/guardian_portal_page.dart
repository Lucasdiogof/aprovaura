import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/age/domain/age_repository.dart';
import 'package:aura/features/age/l10n/age_strings.dart';
import 'package:aura/features/age/presentation/guardian_portal_cubit.dart';
import 'package:aura/features/age/presentation/widgets/age_layout.dart';
import 'package:aura/shared/widgets/app_button.dart';

const _privacyUrl = 'https://lucksrei.com/projects/aura/privacy/';

/// Fragmento da URL capturado ANTES de o roteador reescrever o endereço (o go_router na web descarta o `#t=`).
String guardianBootFragment = '';

/// Token do link do e-mail: `?t=` ou, se vier no fragmento, `#t=`. Nunca é logado nem guardado.
String guardianTokenFrom(Uri uri, String fragment) {
  final q = uri.queryParameters['t'];
  if (q != null && q.isNotEmpty) return q;
  final i = fragment.indexOf('t=');
  if (i < 0) return '';
  return fragment.substring(i + 2).split('&').first;
}

/// Idioma da página do responsável: `lang=` do link, senão o do aparelho.
AppLanguage guardianLanguage(Uri uri) =>
    AgeStrings.parse(uri.queryParameters['lang']) ??
    AppLanguage.fromDeviceLocale();

/// Página PÚBLICA do responsável (rota `/responsavel`, sem sessão, fora dos gates). A credencial é o token do
/// e-mail. Autoriza (uso único, com declaração de maior de 18 e responsável legal), revoga cada escopo e exclui a
/// conta do menor (duas confirmações).
class GuardianPortalPage extends StatefulWidget {
  const GuardianPortalPage({
    required this.token,
    required this.language,
    required this.api,
    super.key,
  });
  final String token;
  final AppLanguage language;
  final GuardianPortalApi api;

  @override
  State<GuardianPortalPage> createState() => _GuardianPortalPageState();
}

class _GuardianPortalPageState extends State<GuardianPortalPage> {
  late final _cubit = GuardianPortalCubit(widget.api, widget.token)..load();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  AgeStrings get _s => AgeStrings(widget.language);

  Future<void> _openPrivacy() async {
    try {
      await launchUrl(
        Uri.parse(_privacyUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {}
  }

  Future<void> _delete() async {
    final s = _s;
    Future<bool> ask(String title, String body, String yes) async =>
        await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(title),
            content: Text(body),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(s.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(yes),
              ),
            ],
          ),
        ) ??
        false;
    if (!await ask(s.deleteTitle, s.deleteBody1, s.deleteContinue)) return;
    if (!mounted) return;
    if (!await ask(s.deleteTitle2, s.deleteBody2, s.deleteConfirm)) return;
    await _cubit.delete();
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return BlocBuilder<GuardianPortalCubit, GuardianPortalState>(
      bloc: _cubit,
      builder: (context, st) {
        final v = st.view;
        final children = <Widget>[];
        if (st.deleted) {
          children.add(AgeBody(s.deletedDone));
        } else if (v == null) {
          children.add(
            AgeBody(
              st.loading ? s.loading : s.portalError(st.error ?? 'generic'),
            ),
          );
          if (!st.loading) {
            children.add(
              TextButton(onPressed: _cubit.load, child: Text(s.retry)),
            );
          }
        } else if (v.state == 'invalid') {
          children.add(AgeBody(s.invalidLink));
        } else if (v.state == 'expired') {
          children.add(AgeBody(s.expiredLink));
        } else {
          children
            ..add(AgeBody(s.requestFrom(v.childName, v.childEmailMasked)))
            ..add(const SizedBox(height: 12))
            ..add(AgeBody(s.whatWeHandle))
            ..add(const SizedBox(height: 20))
            ..add(
              v.state == 'pending'
                  ? _Decision(
                      key: const Key('guardian-decision'),
                      view: v,
                      strings: s,
                      busy: st.busy,
                      onDecide: (use, share, ai) =>
                          _cubit.decide(use: use, share: share, ai: ai),
                    )
                  : _Manage(
                      view: v,
                      strings: s,
                      busy: st.busy,
                      onScope: _cubit.setScope,
                    ),
            )
            ..add(const SizedBox(height: 16))
            ..add(
              TextButton(
                key: const Key('guardian-delete'),
                onPressed: st.busy ? null : _delete,
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                child: Text(s.deleteAccount),
              ),
            );
        }
        if (st.error != null && (v != null || st.deleted)) {
          children
            ..add(const SizedBox(height: 8))
            ..add(
              Text(
                s.portalError(st.error!),
                key: const Key('guardian-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            );
        }
        children.add(
          TextButton(onPressed: _openPrivacy, child: Text(s.privacy)),
        );
        return AgeLayout(title: s.portalTitle, children: children);
      },
    );
  }
}

class _Decision extends StatefulWidget {
  const _Decision({
    required this.view,
    required this.strings,
    required this.busy,
    required this.onDecide,
    super.key,
  });
  final GuardianView view;
  final AgeStrings strings;
  final bool busy;
  final void Function(bool use, bool share, bool ai) onDecide;

  @override
  State<_Decision> createState() => _DecisionState();
}

class _DecisionState extends State<_Decision> {
  bool _declared = false, _use = false, _share = false, _ai = false;

  bool get _canSend {
    if (!_declared || widget.busy) return false;
    // Menor de 16 (needs_use): a autorização de uso é obrigatória. Senão basta uma opção marcada.
    return widget.view.needsUse
        ? _use
        : ((_share && widget.view.needsShare) || (_ai && widget.view.needsAi));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final v = widget.view;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (v.needsUse)
          CheckboxListTile(
            key: const Key('guardian-use'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _use,
            onChanged: (x) => setState(() => _use = x ?? false),
            title: Text(s.useOption),
          ),
        if (v.needsShare)
          CheckboxListTile(
            key: const Key('guardian-share'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _share,
            onChanged: (x) => setState(() => _share = x ?? false),
            title: Text(s.shareOption),
            subtitle: v.wantShare ? Text(s.shareRequested) : null,
          ),
        if (v.needsAi)
          _AiBox(
            strings: s,
            value: _ai,
            onChanged: (x) => setState(() => _ai = x),
          ),
        const Divider(),
        CheckboxListTile(
          key: const Key('guardian-declaration'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _declared,
          onChanged: (x) => setState(() => _declared = x ?? false),
          title: Text(s.declaration),
        ),
        const SizedBox(height: 12),
        AppButton(
          key: const Key('guardian-authorize'),
          label: s.authorize,
          isLoading: widget.busy,
          onPressed: _canSend
              ? () => widget.onDecide(
                  v.needsUse && _use,
                  v.needsShare && _share,
                  v.needsAi && _ai,
                )
              : null,
        ),
      ],
    );
  }
}

class _Manage extends StatelessWidget {
  const _Manage({
    required this.view,
    required this.strings,
    required this.busy,
    required this.onScope,
  });
  final GuardianView view;
  final AgeStrings strings;
  final bool busy;
  final void Function(String scope, bool granted) onScope;

  Widget _row(BuildContext context, String scope, String label, bool on) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        subtitle: Text(
          on ? strings.granted : strings.notGranted,
          style: TextStyle(
            color: on
                ? context.colors.textPrimary
                : context.colors.textSecondary,
          ),
        ),
        trailing: OutlinedButton(
          key: Key('guardian-scope-$scope'),
          onPressed: busy ? null : () => onScope(scope, !on),
          child: Text(on ? strings.revoke : strings.grantAgain),
        ),
      );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        strings.grantedTitle,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 4),
      AgeBody(strings.manageHint),
      if (view.needsUse)
        _row(context, 'use', strings.useScope, view.useGranted),
      if (view.needsShare)
        _row(context, 'share', strings.shareScope, view.shareGranted),
      if (view.needsAi) ...[
        const Divider(),
        Text(strings.aiBoxTitle, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        AgeBody(strings.aiSeparateNote),
        _row(context, 'ai', strings.aiScope, view.aiGranted),
      ],
    ],
  );
}

/// Caixa própria da IA de correção: escopo separado de uso e de compartilhamento, sempre opcional.
class _AiBox extends StatelessWidget {
  const _AiBox({
    required this.strings,
    required this.value,
    required this.onChanged,
  });
  final AgeStrings strings;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('guardian-ai-box'),
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      border: Border.all(color: context.colors.border),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.aiBoxTitle, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        AgeBody(strings.aiSeparateNote),
        CheckboxListTile(
          key: const Key('guardian-ai'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: value,
          onChanged: (x) => onChanged(x ?? false),
          title: Text(strings.aiOption),
        ),
      ],
    ),
  );
}
