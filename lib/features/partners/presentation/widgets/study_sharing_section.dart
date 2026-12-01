import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// "Acompanhamento pelo professor" em Minha conta (só para quem tem professor vinculado). Todas as idades:
/// adulto autoriza por si; menor pede a autorização do RESPONSÁVEL, que chega por e-mail com link (Edge Function
/// guardian-consent-request + página pública /responsavel). A regra é do banco; aqui só a interface.
class StudySharingSection extends StatefulWidget {
  const StudySharingSection({super.key});

  @override
  State<StudySharingSection> createState() => _StudySharingSectionState();
}

class _StudySharingSectionState extends State<StudySharingSection> {
  Map<String, dynamic>? _s;
  bool _busy = false;
  SupabaseClient get _db => sl<SupabaseClient>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _db.rpc<dynamic>('get_my_sharing_authorization');
      if (mounted && r is Map) setState(() => _s = Map<String, dynamic>.from(r));
    } catch (_) {
      // sem rede ou servidor antigo: a seção simplesmente não aparece
    }
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _run(Future<void> Function() op, String okMsg, String failMsg) async {
    setState(() => _busy = true);
    try {
      await op();
      if (mounted) _toast(okMsg);
    } catch (_) {
      if (mounted) _toast(failMsg);
    }
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _toggle(bool on, String Function(String, String, String) pick) => _run(
    () => _db.rpc<dynamic>('set_study_sharing', params: {'p_granted': on, 'p_version': 'app-v1'}),
    on
        ? pick('Acompanhamento ativado.', 'Monitoring enabled.', 'Acompañamiento activado.')
        : pick('Acompanhamento desativado.', 'Monitoring disabled.', 'Acompañamiento desactivado.'),
    pick('Não foi possível alterar.', 'Could not change it.', 'No se pudo cambiar.'),
  );

  Future<void> _authorize(String Function(String, String, String) pick, String lang) async {
    final emailCtl = TextEditingController();
    var band = 'adult';
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(pick('Autorizar acompanhamento', 'Authorize monitoring', 'Autorizar acompañamiento')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pick(
                  'Seu professor poderá ver seu nome e suas estatísticas de estudo. Você pode desligar quando quiser.',
                  'Your teacher will be able to see your name and study statistics. You can turn it off any time.',
                  'Tu profesor podrá ver tu nombre y tus estadísticas de estudio. Puedes desactivarlo cuando quieras.',
                )),
                const SizedBox(height: 12),
                Text(pick('Sua idade', 'Your age', 'Tu edad'), style: const TextStyle(fontWeight: FontWeight.w700)),
                for (final o in const ['adult', '16_17', '13_15', 'under_13'])
                  ListTile(
                    key: Key('band-$o'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(band == o ? Icons.radio_button_checked : Icons.radio_button_off),
                    title: Text(switch (o) {
                      'adult' => pick('18 anos ou mais', '18 or older', '18 años o más'),
                      '16_17' => pick('16 a 17 anos', '16 to 17', '16 a 17 años'),
                      '13_15' => pick('13 a 15 anos', '13 to 15', '13 a 15 años'),
                      _ => pick('Menos de 13 anos', 'Under 13', 'Menos de 13 años'),
                    }),
                    onTap: () => setD(() => band = o),
                  ),
                if (band != 'adult') ...[
                  const SizedBox(height: 8),
                  Text(pick(
                    'Para menores, o responsável precisa autorizar. Enviaremos um link para o e-mail dele(a).',
                    'For minors, a guardian must authorize. We will send a link to their e-mail.',
                    'Para menores, el responsable debe autorizar. Enviaremos un enlace a su correo.',
                  )),
                  TextField(
                    key: const Key('guardian-email'),
                    controller: emailCtl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(labelText: pick('E-mail do responsável', 'Guardian e-mail', 'Correo del responsable')),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
            FilledButton(
              key: const Key('sharing-confirm'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(band == 'adult' ? pick('Autorizar', 'Authorize', 'Autorizar') : pick('Enviar pedido', 'Send request', 'Enviar solicitud')),
            ),
          ],
        ),
      ),
    );
    if (go != true || !mounted) return;
    if (band == 'adult') {
      await _run(
        () async {
          await _db.rpc<dynamic>('set_my_age_band', params: {'p_band': 'adult'});
          await _db.rpc<dynamic>('authorize_adult_sharing', params: {'p_version': 'app-v1'});
        },
        pick('Acompanhamento autorizado.', 'Monitoring authorized.', 'Acompañamiento autorizado.'),
        pick(
          'Não foi possível autorizar. Se você já se declarou menor, fale com o suporte.',
          'Could not authorize. If you already declared yourself a minor, contact support.',
          'No se pudo autorizar. Si ya te declaraste menor, contacta a soporte.',
        ),
      );
    } else {
      await _run(
        () async {
          final r = await _db.functions.invoke(
            'guardian-consent-request',
            body: {'age_band': band, 'guardian_email': emailCtl.text.trim(), 'lang': lang},
          );
          if (r.status != 200) throw StateError('request');
        },
        pick('Pedido enviado ao responsável.', 'Request sent to your guardian.', 'Solicitud enviada al responsable.'),
        pick(
          'Não foi possível enviar. Confira o e-mail (diferente do seu) e tente de novo.',
          'Could not send. Check the e-mail (different from yours) and try again.',
          'No se pudo enviar. Revisa el correo (distinto del tuyo) e inténtalo de nuevo.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    String pick(String pt, String en, String es) => switch (language) {
      AppLanguage.portuguese => pt,
      AppLanguage.english => en,
      AppLanguage.spanish => es,
    };
    final lang = switch (language) {
      AppLanguage.portuguese => 'pt',
      AppLanguage.english => 'en',
      AppLanguage.spanish => 'es',
    };
    final s = _s;
    if (s == null || s['has_partner'] != true) return const SizedBox.shrink();
    final shares = s['shares'] == true;
    final eligible = s['eligible'] == true;
    final pending = s['pending'] as Map?;
    final String subtitle;
    final String? actionLabel;
    final VoidCallback? action;
    if (shares) {
      subtitle = pick('Ativo: seu professor vê seu nome e suas estatísticas de estudo.', 'On: your teacher sees your name and study statistics.', 'Activo: tu profesor ve tu nombre y tus estadísticas de estudio.');
      actionLabel = pick('Desativar', 'Turn off', 'Desactivar');
      action = () => _toggle(false, pick);
    } else if (eligible) {
      subtitle = pick('Autorizado, mas desativado. O professor vê só o status de assinatura.', 'Authorized but off. The teacher only sees subscription status.', 'Autorizado pero desactivado. El profesor solo ve el estado de suscripción.');
      actionLabel = pick('Ativar', 'Turn on', 'Activar');
      action = () => _toggle(true, pick);
    } else if (pending != null) {
      subtitle = pick('Aguardando o responsável (${pending['email_masked']}).', 'Waiting for your guardian (${pending['email_masked']}).', 'Esperando al responsable (${pending['email_masked']}).');
      actionLabel = pick('Reenviar', 'Resend', 'Reenviar');
      action = () => _authorize(pick, lang);
    } else {
      subtitle = pick('Desligado. O professor vê só o status de assinatura.', 'Off. The teacher only sees subscription status.', 'Desactivado. El profesor solo ve el estado de suscripción.');
      actionLabel = pick('Autorizar', 'Authorize', 'Autorizar');
      action = () => _authorize(pick, lang);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        key: const Key('study-sharing-card'),
        padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.colors.border),
        ),
        child: Row(
          children: [
            Icon(Icons.visibility_outlined, color: context.colors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pick('Acompanhamento pelo professor', 'Teacher monitoring', 'Acompañamiento del profesor'),
                    style: TextStyle(fontWeight: FontWeight.w700, color: context.colors.textPrimary),
                  ),
                  Text(subtitle, style: TextStyle(fontSize: 12.5, color: context.colors.textSecondary)),
                ],
              ),
            ),
            TextButton(key: const Key('sharing-action'), onPressed: _busy ? null : action, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
