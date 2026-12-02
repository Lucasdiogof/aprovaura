import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/payments/domain/payments.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';

/// Pix compacto (vive dentro de um bottom sheet): título, plano/preço com o
/// prazo em chip, QR, código em caixa, copiar e "Verificar pagamento". A
/// atualização automática é proporcional (5s → 10s → 20s → 30s) e para quando
/// expira ou aprova. [onCheck] consulta o servidor e devolve
/// 'approved' | 'pending' | 'expired' | 'rejected'.
class PixPaymentPanel extends StatefulWidget {
  const PixPaymentPanel({
    super.key,
    required this.charge,
    required this.planName,
    required this.priceLabel,
    required this.onCheck,
    this.onNewCharge,
    this.generating = false,
  });
  final PixCharge charge;
  final String planName;
  final String priceLabel;
  final Future<String> Function() onCheck;
  final VoidCallback? onNewCharge;

  /// Gerando um novo Pix: loader de brilhos no lugar do QR.
  final bool generating;

  @override
  State<PixPaymentPanel> createState() => _PixPaymentPanelState();
}

class _PixPaymentPanelState extends State<PixPaymentPanel> {
  Timer? _tick;
  Timer? _poll;
  int _attempt = 0;
  bool _busy = false;
  bool _copied = false;
  String _status = 'pending';
  // Decodificado uma vez (o tick de 1s reconstrói o widget a cada segundo).
  Uint8List? _qr;

  void _decodeQr() {
    final b = widget.charge.qrBase64;
    _qr = b == null ? null : base64Decode(b);
  }

  @override
  void didUpdateWidget(PixPaymentPanel old) {
    super.didUpdateWidget(old);
    if (old.charge.qrBase64 != widget.charge.qrBase64) _decodeQr();
  }

  @override
  void initState() {
    super.initState();
    _decodeQr();
    _tick = Timer.periodic(
      const Duration(seconds: 1),
      (_) => mounted ? setState(() {}) : null,
    );
    _schedule();
  }

  void _schedule() {
    const steps = [5, 10, 20, 30];
    _poll?.cancel();
    _poll = Timer(Duration(seconds: steps[_attempt.clamp(0, 3)]), () async {
      if (!mounted || widget.charge.expired || _status != 'pending') return;
      await _check();
      _attempt++;
      _schedule();
    });
  }

  Future<void> _check() async {
    if (_busy) return;
    setState(() => _busy = true);
    final st = await widget.onCheck();
    if (mounted) {
      setState(() {
        _busy = false;
        _status = st;
      });
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _poll?.cancel();
    super.dispose();
  }

  String _remaining() {
    final d = widget.charge.expiresAt?.difference(DateTime.now());
    if (d == null || d.isNegative) return '00:00';
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  BoxDecoration _box(AppColors colors) => BoxDecoration(
    color: colors.background,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: colors.border),
  );

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    final colors = context.colors;
    final theme = Theme.of(context).textTheme;
    final c = widget.charge;
    final expired = c.expired || _status == 'expired';
    final days = c.plan == PayPlan.annual ? 365 : 30;
    final showChip = !expired && _status != 'approved';
    final children = <Widget>[
      Text(
        t(
          'Aguardando confirmação',
          'Awaiting confirmation',
          'Esperando confirmación',
        ),
        textAlign: TextAlign.center,
        style: theme.titleLarge?.copyWith(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        t(
          'Pague o Pix no app do seu banco. O acesso é liberado assim que for confirmado.',
          'Pay the Pix in your bank app. Access is released as soon as it is confirmed.',
          'Paga el Pix en la app de tu banco. El acceso se libera en cuanto se confirme.',
        ),
        textAlign: TextAlign.center,
        style: theme.bodyMedium?.copyWith(color: colors.textSecondary),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: _box(colors),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${widget.planName} · ${widget.priceLabel}',
                  style: theme.titleSmall?.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (showChip) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.auraViolet.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      t(
                        'expira em ${_remaining()}',
                        'expires in ${_remaining()}',
                        'expira en ${_remaining()}',
                      ),
                      style: theme.labelMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(
              t(
                'Acesso por $days dias · Pix avulso, não renova sozinho',
                'Access for $days days · One-time Pix, does not renew by itself',
                'Acceso por $days días · Pix único, no se renueva solo',
              ),
              style: theme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
    ];
    if (widget.generating) {
      children.add(const PixLoadingArea());
    } else if (_status == 'approved') {
      children.add(
        Text(
          t('Pagamento confirmado!', 'Payment confirmed!', '¡Pago confirmado!'),
          textAlign: TextAlign.center,
        ),
      );
    } else if (expired) {
      children.addAll([
        Text(
          t('Este Pix expirou.', 'This Pix has expired.', 'Este Pix expiró.'),
          textAlign: TextAlign.center,
          style: theme.bodyMedium?.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: 12),
        if (widget.onNewCharge != null)
          FilledButton(
            onPressed: widget.onNewCharge,
            child: Text(
              t('Gerar novo Pix', 'Generate new Pix', 'Generar nuevo Pix'),
            ),
          ),
      ]);
    } else {
      children.addAll([
        if (_qr != null) ...[
          Center(
            child: Image.memory(
              _qr!,
              gaplessPlayback: true,
              width: 180,
              height: 180,
            ),
          ),
          const SizedBox(height: 12),
        ],
        Container(
          padding: const EdgeInsets.all(12),
          decoration: _box(colors),
          child: SelectableText(
            c.qrCode ?? '',
            maxLines: 3,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: colors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          icon: Icon(_copied ? Icons.check : Icons.copy),
          label: Text(
            _copied
                ? t('Copiado!', 'Copied!', '¡Copiado!')
                : t('Copiar código Pix', 'Copy Pix code', 'Copiar código Pix'),
          ),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: c.qrCode ?? ''));
            if (!mounted) return;
            setState(() => _copied = true);
            unawaited(
              Future<void>.delayed(const Duration(seconds: 2), () {
                if (mounted) setState(() => _copied = false);
              }),
            );
          },
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: _busy ? null : _check,
            child: Text(
              t('Verificar pagamento', 'Check payment', 'Verificar pago'),
            ),
          ),
        ),
      ]);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// Área do QR enquanto o Pix é gerado/consultado: altura reservada, sem pulo.
class PixLoadingArea extends StatelessWidget {
  const PixLoadingArea({super.key});

  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 180, child: Center(child: AppAuraLoader.medium()));
}
