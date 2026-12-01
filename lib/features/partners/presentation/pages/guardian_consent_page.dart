import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Página PÚBLICA do responsável (/responsavel?t=TOKEN, sem login e sem CAPTCHA): mostra o pedido, permite autorizar,
/// recusar e, depois, revogar pelo mesmo link. Toda a regra (validade, token, idempotência) vive no banco
/// (peek_guardian_consent / respond_guardian_consent).
class GuardianConsentPage extends StatefulWidget {
  const GuardianConsentPage({super.key, required this.token});
  final String? token;

  @override
  State<GuardianConsentPage> createState() => _GuardianConsentPageState();
}

class _GuardianConsentPageState extends State<GuardianConsentPage> {
  Map<String, dynamic>? _info;
  bool _busy = false;
  bool _failed = false;
  String? _result; // confirmed | declined | revoked | ...

  SupabaseClient get _db => sl<SupabaseClient>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = widget.token;
    if (t == null || t.isEmpty) {
      setState(() => _info = {'status': 'invalid'});
      return;
    }
    setState(() => _failed = false);
    try {
      final r = await _db.rpc<dynamic>('peek_guardian_consent', params: {'p_token': t});
      if (mounted) setState(() => _info = Map<String, dynamic>.from(r as Map));
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _respond(bool accept) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final r = await _db.rpc<dynamic>(
        'respond_guardian_consent',
        params: {'p_token': widget.token, 'p_accept': accept},
      );
      if (mounted) setState(() => _result = (r as Map)['status'] as String?);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleCubit>().state;
    String pick(String pt, String en, String es) => switch (lang) {
      AppLanguage.portuguese => pt,
      AppLanguage.english => en,
      AppLanguage.spanish => es,
    };
    final status = _result ?? (_info?['status'] as String?);
    final name = (_info?['student_name'] as String?)?.trim();
    final who = (name == null || name.isEmpty) ? pick('o aluno', 'the student', 'el alumno') : name;
    final c = context.colors;

    String title = pick('Autorização do responsável', 'Guardian authorization', 'Autorización del responsable');
    String body = '…';
    var actions = <Widget>[];
    switch (status) {
      case 'pending':
        body = pick(
          '$who usa o AprovaAura e indicou você como responsável. Se você autorizar, o professor parceiro vinculado a $who poderá ver o desempenho de estudo dele(a) (nome e estatísticas de estudo). Nenhum e-mail nem dado de pagamento é compartilhado. Você pode revogar depois, por este mesmo link.',
          '$who uses AprovaAura and listed you as their guardian. If you authorize, the partner teacher linked to $who can see their study performance (name and study statistics). No e-mail or payment data is shared. You can revoke later with this same link.',
          '$who usa AprovaAura y te indicó como responsable. Si autorizas, el profesor socio vinculado a $who podrá ver su desempeño de estudio (nombre y estadísticas). No se comparte correo ni datos de pago. Puedes revocar después con este mismo enlace.',
        );
        actions = [
          FilledButton(
            key: const Key('guardian-accept'),
            onPressed: _busy ? null : () => _respond(true),
            child: Text(pick('Autorizo', 'I authorize', 'Autorizo')),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('guardian-decline'),
            onPressed: _busy ? null : () => _respond(false),
            child: Text(pick('Não autorizo', 'I do not authorize', 'No autorizo')),
          ),
        ];
      case 'confirmed' || 'already':
        title = pick('Autorização ativa', 'Authorization active', 'Autorización activa');
        body = pick(
          'Você autorizou o acompanhamento de $who. Para encerrar a qualquer momento, use o botão abaixo.',
          'You authorized the monitoring of $who. To end it at any time, use the button below.',
          'Autorizaste el acompañamiento de $who. Para terminarlo en cualquier momento, usa el botón de abajo.',
        );
        actions = [
          OutlinedButton(
            key: const Key('guardian-revoke'),
            onPressed: _busy ? null : () => _respond(false),
            child: Text(pick('Revogar autorização', 'Revoke authorization', 'Revocar autorización')),
          ),
        ];
      case 'revoked':
        title = pick('Autorização revogada', 'Authorization revoked', 'Autorización revocada');
        body = pick(
          'O professor não verá mais o desempenho de $who.',
          'The teacher will no longer see the performance of $who.',
          'El profesor ya no verá el desempeño de $who.',
        );
      case 'declined':
        title = pick('Pedido recusado', 'Request declined', 'Solicitud rechazada');
        body = pick(
          'Nada será compartilhado. Obrigado pela resposta.',
          'Nothing will be shared. Thank you for your answer.',
          'No se compartirá nada. Gracias por tu respuesta.',
        );
      case 'expired':
        title = pick('Link expirado', 'Link expired', 'Enlace expirado');
        body = pick(
          'Este pedido expirou. Peça para $who enviar um novo pelo app.',
          'This request expired. Ask $who to send a new one from the app.',
          'Esta solicitud expiró. Pide a $who que envíe una nueva desde la app.',
        );
      case 'superseded':
        title = pick('Link substituído', 'Link replaced', 'Enlace reemplazado');
        body = pick(
          'Existe um pedido mais novo para este aluno. Use o link do e-mail mais recente.',
          'A newer request exists for this student. Use the link in the latest e-mail.',
          'Existe una solicitud más nueva para este alumno. Usa el enlace del correo más reciente.',
        );
      case 'invalid':
        title = pick('Link inválido', 'Invalid link', 'Enlace inválido');
        body = pick(
          'Este link não é válido. Confira o e-mail recebido.',
          'This link is not valid. Check the e-mail you received.',
          'Este enlace no es válido. Revisa el correo recibido.',
        );
      default:
        if (_failed) {
          body = pick(
            'Não foi possível carregar. Verifique a conexão e tente de novo.',
            'Could not load. Check your connection and try again.',
            'No se pudo cargar. Revisa tu conexión e inténtalo de nuevo.',
          );
          actions = [
            TextButton(
              onPressed: _load,
              child: Text(pick('Tentar de novo', 'Try again', 'Reintentar')),
            ),
          ];
        }
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'AprovaAura',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c.textPrimary),
                  ),
                  const SizedBox(height: 16),
                  Text(body, style: TextStyle(fontSize: 15, height: 1.4, color: c.textPrimary)),
                  if (_failed && status != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        pick('Não foi possível concluir. Tente de novo.', 'Could not complete. Try again.', 'No se pudo completar. Inténtalo de nuevo.'),
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  const SizedBox(height: 24),
                  ...actions,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
