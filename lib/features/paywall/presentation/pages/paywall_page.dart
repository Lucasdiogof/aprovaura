import 'dart:async';

import 'package:aura/core/attribution/campaign_attribution.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/payments/domain/payments.dart';
import 'package:aura/features/payments/presentation/cubit/payments_cubit.dart';
import 'package:aura/features/payments/presentation/widgets/pix_payment_panel.dart';
import 'package:aura/features/paywall/presentation/payment_result.dart';
import 'package:aura/features/paywall/presentation/widgets/paywall_common.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';
import 'package:aura/shared/utils/external_link.dart';
import 'package:aura/features/aurudo_reaction/presentation/aura_particles.dart';
import 'package:aura/shared/widgets/app_button.dart' show LoadingLabel;
import 'package:aura/shared/widgets/aura_glow_button.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';
import 'package:aura/shared/widgets/aura/aurudo_illustration.dart';

/// Tela de assinatura Premium. Obrigatória quando o acesso está bloqueado
/// (sem botão voltar) e opcional, com "fechar", quando o acesso já está
/// liberado (ex.: teste querendo assinar antes do fim). Nada aqui concede
/// acesso: o "sucesso" só aparece depois que o servidor confirmou e o
/// AccessCubit reabriu o acesso.
class PaywallPage extends StatelessWidget {
  const PaywallPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<PaymentsCubit>()..load(),
    child: const _PaywallView(),
  );
}

enum _Variant {
  trialExpired,
  subscriptionExpired,
  existingUser,
  none,
  voluntary,
  pending,
  declined,
  unavailable,
  active,
}

class _PlanOption {
  const _PlanOption(this.plan, this.label, this.value, this.store);
  final PayPlan plan;
  final String label;
  final double? value;
  final StorePlan? store;
}

class _PaywallView extends StatefulWidget {
  const _PaywallView();

  @override
  State<_PaywallView> createState() => _PaywallViewState();
}

class _PaywallViewState extends State<_PaywallView> {
  PayPlan _plan = PayPlan.annual;
  String _method = 'card';
  bool _wasBlocked = false;
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    unawaited(campaignAttribution?.event('paywall_view'));
  }

  List<_PlanOption> _options(
    PaymentsState s,
    PortalStrings t,
    PayProvider here,
  ) {
    final out = <_PlanOption>[];
    if (here == PayProvider.mercadopago) {
      for (final o in s.config.catalog.where(
        (o) => o.provider == PayProvider.mercadopago && o.priceCents != null,
      )) {
        out.add(
          _PlanOption(
            o.plan,
            t.money(o.priceCents!),
            o.priceCents! / 100,
            null,
          ),
        );
      }
    } else {
      for (final p in s.plans) {
        out.add(_PlanOption(p.offer.plan, p.priceLabel, p.value, p));
      }
    }
    out.sort((a, b) => a.plan.index.compareTo(b.plan.index));
    return out;
  }

  _Variant _variant(
    AccessCubit access,
    PaymentsState pay,
    bool providerReady,
    bool hasPlans,
  ) {
    final st = access.state;
    if (pay.current != null && st.status.allowed && !st.status.isBlocked)
      return _Variant.active;
    if (pay.charge != null ||
        pay.phase == PayPhase.pending ||
        st.context.pendingPayment)
      return _Variant.pending;
    if (pay.phase == PayPhase.failed && pay.failure == null)
      return _Variant.declined;
    if (pay.phase == PayPhase.failed &&
        pay.failure != null &&
        !isConnectionFailure(pay.failure!)) {
      return pay.overview.subscriptions.isEmpty && pay.config.catalog.isEmpty
          ? _Variant.unavailable
          : _Variant.declined;
    }
    if (pay.phase != PayPhase.loading &&
        pay.phase != PayPhase.idle &&
        (!providerReady || !hasPlans)) {
      return _Variant.unavailable;
    }
    if (access.gate == AccessGate.open) return _Variant.voluntary;
    return switch (st.context.reason) {
      BlockReason.trialExpired => _Variant.trialExpired,
      BlockReason.subscriptionExpired => _Variant.subscriptionExpired,
      BlockReason.existingUser => _Variant.existingUser,
      BlockReason.none => _Variant.none,
    };
  }

  (String, String, AurudoPose) _copy(
    PortalStrings t,
    _Variant v,
  ) => switch (v) {
    _Variant.trialExpired => (
      t(
        'Suas 72 horas gratuitas terminaram',
        'Your 72 free hours have ended',
        'Tus 72 horas gratis terminaron',
      ),
      t(
        'Continue sua preparação sem perder o ritmo: assine o Premium e siga de onde parou. Seu histórico e seu progresso estão guardados.',
        'Keep your preparation going: subscribe to Premium and pick up where you left off. Your history and progress are safe.',
        'Sigue con tu preparación: suscríbete a Premium y continúa donde lo dejaste. Tu historial y tu progreso están guardados.',
      ),
      AurudoPose.studying,
    ),
    _Variant.subscriptionExpired => (
      t('Seu Premium terminou', 'Your Premium has ended', 'Tu Premium terminó'),
      t(
        'O acesso ao conteúdo foi encerrado. Renove para continuar estudando: sua conta e seu progresso continuam aqui.',
        'Access to the content has ended. Renew to keep studying: your account and progress are still here.',
        'El acceso al contenido terminó. Renueva para seguir estudiando: tu cuenta y tu progreso siguen aquí.',
      ),
      AurudoPose.thinking,
    ),
    _Variant.existingUser => (
      t(
        'Conheça o AprovAura Premium',
        'Meet AprovAura Premium',
        'Conoce AprovAura Premium',
      ),
      t(
        'O AprovAura agora funciona por assinatura. Seu histórico, seu progresso e suas conquistas continuam preservados e voltam assim que você assinar.',
        'AprovAura now works by subscription. Your history, progress and achievements are preserved and come back as soon as you subscribe.',
        'AprovAura ahora funciona por suscripción. Tu historial, tu progreso y tus logros siguen preservados y vuelven en cuanto te suscribas.',
      ),
      AurudoPose.neutral,
    ),
    _Variant.none => (
      t(
        'Assine o AprovAura Premium',
        'Subscribe to AprovAura Premium',
        'Suscríbete a AprovAura Premium',
      ),
      t(
        'Questões, simulados, redações e revisão dos seus erros, em todos os seus aparelhos com a mesma conta.',
        'Questions, mock exams, essays and review of your mistakes, on all your devices with the same account.',
        'Preguntas, simulacros, redacciones y revisión de tus errores, en todos tus dispositivos con la misma cuenta.',
      ),
      AurudoPose.neutral,
    ),
    _Variant.voluntary => (
      t('Seja Premium', 'Go Premium', 'Hazte Premium'),
      t(
        'Tudo para estudar com constância, em um só plano.',
        'Everything you need to study consistently, in one plan.',
        'Todo lo que necesitas para estudiar con constancia, en un solo plan.',
      ),
      AurudoPose.farmingAura,
    ),
    _Variant.active => (
      t(
        'Seu Premium está ativo',
        'Your Premium is active',
        'Tu Premium está activo',
      ),
      t(
        'Sua assinatura está vigente e todo o conteúdo está liberado. Não é preciso assinar de novo.',
        'Your subscription is current and all the content is unlocked. There is no need to subscribe again.',
        'Tu suscripción está vigente y todo el contenido está habilitado. No hace falta suscribirse de nuevo.',
      ),
      AurudoPose.celebrating,
    ),
    // pending/declined/unavailable viram bottom sheet (payment_result.dart).
    _ => ('', '', AurudoPose.neutral),
  };

  List<(IconData, String)> _benefits(PortalStrings t) => [
    (
      Icons.quiz_rounded,
      t(
        'Banco completo de questões e simulados',
        'Full question bank and mock exams',
        'Banco completo de preguntas y simulacros',
      ),
    ),
    (
      Icons.edit_note_rounded,
      t(
        'Redações com rascunhos salvos',
        'Essays with saved drafts',
        'Redacciones con borradores guardados',
      ),
    ),
    (
      Icons.replay_rounded,
      t(
        'Revisão dos seus erros e favoritos',
        'Review of your mistakes and favorites',
        'Revisión de tus errores y favoritos',
      ),
    ),
    (
      Icons.map_rounded,
      t(
        'Mapas, atualidades e trilhas por disciplina',
        'Maps, current affairs and subject tracks',
        'Mapas, actualidades y rutas por asignatura',
      ),
    ),
    (
      Icons.insights_rounded,
      t(
        'Estatísticas, metas diárias e sequência de estudos',
        'Stats, daily goals and study streak',
        'Estadísticas, metas diarias y racha de estudio',
      ),
    ),
    (
      Icons.devices_rounded,
      t(
        'Uma conta no Android, iOS e Web, sempre sincronizada',
        'One account on Android, iOS and Web, always in sync',
        'Una cuenta en Android, iOS y Web, siempre sincronizada',
      ),
    ),
  ];

  String _action = 'buy'; // 'buy' | 'restore': distingue a falha mostrada
  bool _done = false;

  // Fim do fluxo: fecha o paywall e mostra o resultado como sheet sobre a Home.
  // Uma vez só; não faz nada se a tela já foi descartada.
  void _finish(PaymentResult r, PortalStrings t, bool store) {
    if (_done) return;
    _done = true;
    final router = GoRouter.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showPaymentResult(router, r, t, store: store);
    });
  }

  // Só fecha a tela (a sessão continua): volta ao que estava ou vai à Home.
  void _close(BuildContext context) =>
      context.canPop() ? context.pop() : context.go('/home');

  Future<void> _buy(PaymentsCubit cubit, _PlanOption? sel, bool web) async {
    if (sel == null) return;
    _action = 'buy';
    if (web) {
      await cubit.createCharge(
        sel.plan,
        cubit.state.pixUnavailable ? 'card' : _method,
      );
    } else if (sel.store != null) {
      await cubit.buy(sel.store!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    final access = context.watch<AccessCubit>();
    final pay = context.watch<PaymentsCubit>();
    final here = pay.provider;
    final web = here == PayProvider.mercadopago;
    final gate = access.gate;
    if (gate == AccessGate.paywall) _wasBlocked = true;

    return BlocListener<AccessCubit, AccessState>(
      listener: (context, _) {
        // Bloqueio -> aberto: o servidor confirmou. Só então o sucesso aparece.
        if (_wasBlocked && access.gate == AccessGate.open && !_unlocked)
          setState(() => _unlocked = true);
      },
      child: Builder(
        builder: (context) {
          final s = pay.state;
          if (s.pixUnavailable && _method == 'pix')
            _method = 'card'; // Pix recusado pelo servidor: segue no cartão
          if (_unlocked || s.phase == PayPhase.success) {
            _finish(PaymentResult.success, t, !web);
            return const PaywallFrame(
              showMark: false,
              showMascot: false,
              particleStyle: AuraParticlesStyle.burst,
              particleCount: 26,
              children: [],
            );
          }
          // Nada de componentes pela metade: só um loader até as assinaturas carregarem.
          if (s.phase == PayPhase.loading || s.phase == PayPhase.idle) {
            return PaywallLoading(onClose: () => _close(context));
          }
          final pixFlow =
              web &&
              (s.charge?.method == 'pix' ||
                  (s.phase == PayPhase.purchasing &&
                      s.charge == null &&
                      !s.pixUnavailable &&
                      _method == 'pix'));
          if (pixFlow) {
            // Pix é uma tela (QR + código longo): carregando, QR + código ou expirado.
            final charge = s.charge;
            final cubit = context.read<PaymentsCubit>();
            final name = charge?.plan == PayPlan.annual
                ? t('Premium anual', 'Annual Premium', 'Premium anual')
                : t('Premium mensal', 'Monthly Premium', 'Premium mensual');
            // Tela comum do app: barra com título e voltar, conteúdo no padrão das demais páginas.
            return Scaffold(
              backgroundColor: context.colors.background,
              body: Column(
                children: [
                  ModernAppBar(
                    title: t(
                      'Pagamento via Pix',
                      'Pay with Pix',
                      'Pago con Pix',
                    ),
                    showBackButton: true,
                    onBack: () => _close(context),
                  ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: ListView(
                          padding: const EdgeInsets.all(
                            AppSpacing.pageHorizontal,
                          ),
                          children: [
                            charge == null
                                ? const Padding(
                                    padding: EdgeInsets.only(top: 140),
                                    child: PixLoadingArea(),
                                  )
                                : PixPaymentPanel(
                                    key: ValueKey(charge.id),
                                    charge: charge,
                                    planName: name,
                                    priceLabel: t.money(charge.amountCents),
                                    onCheck: cubit.checkCharge,
                                    generating: s.phase == PayPhase.purchasing,
                                    onNewCharge: () => unawaited(
                                      cubit.createCharge(charge.plan, 'pix'),
                                    ),
                                  ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
          if (web && s.charge != null && s.charge!.method != 'pix') {
            // Checkout pendente (cartão MP): mesma linguagem da tela do Pix.
            return Scaffold(
              backgroundColor: context.colors.background,
              body: Column(
                children: [
                  ModernAppBar(
                    title: t(
                      'Aguardando confirmação',
                      'Awaiting confirmation',
                      'Esperando confirmación',
                    ),
                    showBackButton: true,
                    onBack: () => _close(context),
                  ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: ListView(
                          padding: const EdgeInsets.all(
                            AppSpacing.pageHorizontal,
                          ),
                          children: [
                            _PendingCharge(
                              t: t,
                              charge: s.charge!,
                              options: const [],
                              cubit: context.read<PaymentsCubit>(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
          final options = _options(s, t, here);
          final providerReady = s.canBuy(here);
          final variant = _variant(
            access,
            s,
            providerReady,
            options.isNotEmpty,
          );
          // Já assinante: a tela é "Minha assinatura" (não existe uma tela "Premium ativo" separada).
          if (variant == _Variant.active) return const _GoToMySubscription();
          final result = _resultFor(
            s,
            variant,
            providerReady,
            options.isNotEmpty,
          );
          if (result != null) {
            _finish(result, t, !web);
            return PaywallFrame(
              showMark: false,
              showMascot: false,
              children: const [],
              onClose: () => _close(context),
            );
          }
          final (title, body, pose) = _copy(t, variant);
          final sel =
              options.where((o) => o.plan == _plan).firstOrNull ??
              options.firstOrNull;
          final busy =
              s.phase == PayPhase.validating || s.phase == PayPhase.purchasing;
          final canBuy =
              providerReady &&
              sel != null &&
              variant != _Variant.pending &&
              variant != _Variant.active &&
              !busy;
          final monthly = options
              .where((o) => o.plan == PayPlan.monthly)
              .firstOrNull;
          final annual = options
              .where((o) => o.plan == PayPlan.annual)
              .firstOrNull;
          int? savePct;
          if (monthly?.value != null &&
              annual?.value != null &&
              monthly!.value! > 0) {
            final pct = ((1 - annual!.value! / (monthly.value! * 12)) * 100)
                .round();
            if (pct >= 1) savePct = pct;
          }
          final cubit = context.read<PaymentsCubit>();
          final showPlans =
              options.isNotEmpty &&
              variant != _Variant.pending &&
              variant != _Variant.active &&
              variant != _Variant.unavailable;

          // Botão de assinar fixo no rodapé (fora da rolagem); some em Pix pendente e quando indisponível.
          final pinnedCta =
              variant != _Variant.unavailable && showPlans && s.charge == null
              ? AuraGlowButton(
                  label: _cta(t, web, sel, variant == _Variant.declined),
                  isLoading: busy,
                  loadingLabel: t('Processando…', 'Processing…', 'Procesando…'),
                  onPressed: canBuy
                      ? () => unawaited(_buy(cubit, sel, web))
                      : null,
                )
              : null;

          return PaywallFrame(
            pose: pose,
            showMark: false,
            showMascot: false,
            bottom: pinnedCta,
            alignTop: true,
            aurudoSize: variant == _Variant.active ? 200 : 168,
            onClose: () => _close(context),
            showInfo: true,
            children: [
              PaywallHeading(
                title: title,
                body: body,
                singleLine:
                    variant == _Variant.existingUser ||
                    variant == _Variant.none,
              ),
              SizedBox(
                height: variant == _Variant.active
                    ? AppSpacing.xxl
                    : AppSpacing.xl,
              ),
              ...[
                if (s.phase == PayPhase.cancelled)
                  _Notice(
                    t(
                      'Compra cancelada. Nada foi cobrado.',
                      'Purchase cancelled. Nothing was charged.',
                      'Compra cancelada. No se cobró nada.',
                    ),
                  ),
              ],
              ...[
                if (showPlans) ...[
                  ..._benefits(t).map(
                    (b) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: context.colors.auraViolet.withValues(
                                alpha: 0.14,
                              ),
                              borderRadius: BorderRadius.circular(
                                AppRadius.sm - 2,
                              ),
                            ),
                            child: Icon(
                              b.$1,
                              size: 17,
                              color: context.colors.auraViolet,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              b.$2,
                              style: TextStyle(
                                fontSize: 14.5,
                                color: context.colors.textPrimary,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (annual != null)
                    _PlanCard(
                      t: t,
                      option: annual,
                      selected: sel?.plan == PayPlan.annual,
                      badge: savePct == null
                          ? t('Melhor valor', 'Best value', 'Mejor valor')
                          : t(
                              'Melhor valor · economize $savePct%',
                              'Best value · save $savePct%',
                              'Mejor valor · ahorra $savePct%',
                            ),
                      onTap: () => setState(() => _plan = PayPlan.annual),
                    ),
                  if (annual != null && monthly != null)
                    const SizedBox(height: AppSpacing.md),
                  if (monthly != null)
                    _PlanCard(
                      t: t,
                      option: monthly,
                      selected: sel?.plan == PayPlan.monthly,
                      onTap: () => setState(() => _plan = PayPlan.monthly),
                    ),
                  if (web) ...[
                    const SizedBox(height: AppSpacing.lg),
                    _MethodPicker(
                      t: t,
                      method: s.pixUnavailable ? 'card' : _method,
                      pixUnavailable: s.pixUnavailable,
                      onChanged: (m) => setState(() => _method = m),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    _terms(t, here, sel?.plan ?? PayPlan.monthly),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: context.colors.textSecondary,
                    ),
                  ),
                ],
                if (s.charge != null) ...[
                  _PendingCharge(
                    t: t,
                    charge: s.charge!,
                    options: options,
                    cubit: cubit,
                  ),
                ],
              ],
              if (variant != _Variant.active) ...[
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    if (!web)
                      TextButton(
                        onPressed: busy
                            ? null
                            : () {
                                _action = 'restore';
                                unawaited(cubit.restore());
                              },
                        style: TextButton.styleFrom(
                          disabledForegroundColor: context.colors.textSecondary,
                        ),
                        child: busy && _action == 'restore'
                            ? LoadingLabel(
                                t('Restaurando…', 'Restoring…', 'Restaurando…'),
                              )
                            : Text(
                                t(
                                  'Restaurar compras',
                                  'Restore purchases',
                                  'Restaurar compras',
                                ),
                              ),
                      ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  // Desfechos finais viram bottom sheet sobre a Home; "cancelada" só volta aos planos.
  PaymentResult? _resultFor(
    PaymentsState s,
    _Variant v,
    bool providerReady,
    bool hasPlans,
  ) {
    if (v == _Variant.pending && s.charge == null) return PaymentResult.pending;
    if (s.phase == PayPhase.conflict) return PaymentResult.conflict;
    if (s.restoreEmpty) return PaymentResult.restoreEmpty;
    if (s.phase == PayPhase.failed &&
        s.failure != null &&
        isConnectionFailure(s.failure!)) {
      return PaymentResult.noConnection;
    }
    if (v == _Variant.declined) {
      return s.failure == null
          ? PaymentResult.declined
          : _action == 'restore'
          ? PaymentResult.restoreError
          : PaymentResult.subscribeError;
    }
    if (v == _Variant.unavailable) {
      if (s.failure != null) return PaymentResult.providerUnavailable;
      return providerReady && !hasPlans
          ? PaymentResult.pricesUnavailable
          : PaymentResult.notOffered;
    }
    return null;
  }

  String _cta(PortalStrings t, bool web, _PlanOption? sel, bool retry) {
    if (sel == null) return t('Assinar', 'Subscribe', 'Suscribirse');
    final plan = sel.plan == PayPlan.annual
        ? t('anual', 'annual', 'anual')
        : t('mensal', 'monthly', 'mensual');
    if (web) {
      return _method == 'pix'
          ? t(
              'Gerar Pix · ${sel.label}',
              'Generate Pix · ${sel.label}',
              'Generar Pix · ${sel.label}',
            )
          : t(
              'Assinar com cartão · ${sel.label}',
              'Subscribe by card · ${sel.label}',
              'Suscribirse con tarjeta · ${sel.label}',
            );
    }
    final base = t(
      'Assinar $plan · ${sel.label}',
      'Subscribe $plan · ${sel.label}',
      'Suscribirse $plan · ${sel.label}',
    );
    return retry
        ? t('Tentar novamente', 'Try again', 'Intentar de nuevo')
        : base;
  }

  String _terms(PortalStrings t, PayProvider here, PayPlan plan) {
    switch (here) {
      case PayProvider.apple:
        return t(
          'A assinatura renova automaticamente pelo mesmo valor e período, a menos que seja cancelada pelo menos 24 horas antes do fim do período atual. A cobrança é feita na sua conta Apple. Gerencie ou cancele a qualquer momento nos Ajustes do aparelho.',
          'The subscription renews automatically at the same price and period unless cancelled at least 24 hours before the end of the current period. You are charged through your Apple account. Manage or cancel anytime in your device Settings.',
          'La suscripción se renueva automáticamente por el mismo precio y período, salvo que se cancele al menos 24 horas antes del fin del período actual. El cobro se hace en tu cuenta de Apple. Gestiona o cancela en cualquier momento en los Ajustes del dispositivo.',
        );
      case PayProvider.google:
        return t(
          'A assinatura renova automaticamente pelo mesmo valor e período até ser cancelada. A cobrança é feita na sua conta do Google Play. Cancele a qualquer momento no Google Play.',
          'The subscription renews automatically at the same price and period until cancelled. You are charged through your Google Play account. Cancel anytime in Google Play.',
          'La suscripción se renueva automáticamente por el mismo precio y período hasta que se cancele. El cobro se hace en tu cuenta de Google Play. Cancela en cualquier momento en Google Play.',
        );
      case PayProvider.mercadopago:
        final days = plan == PayPlan.annual ? 365 : 30;
        return _method == 'pix'
            ? t(
                'Pix avulso: você paga uma vez e libera $days dias de acesso. Não renova sozinho: para continuar, gere um novo Pix. O período se soma ao que você já tem.',
                'One-time Pix: you pay once and get $days days of access. It does not renew by itself: to continue, generate a new Pix. The period adds to what you already have.',
                'Pix único: pagas una vez y obtienes $days días de acceso. No se renueva solo: para continuar, genera un nuevo Pix. El período se suma al que ya tienes.',
              )
            : t(
                'Cobrança recorrente no cartão pelo Mercado Pago: renova automaticamente até você cancelar, aqui na sua conta. O pagamento acontece no checkout oficial; o AprovAura não vê os dados do cartão.',
                'Recurring card billing through Mercado Pago: renews automatically until you cancel, here in your account. Payment happens on the official checkout; AprovAura never sees your card data.',
                'Cobro recurrente con tarjeta por Mercado Pago: se renueva automáticamente hasta que canceles, aquí en tu cuenta. El pago ocurre en el checkout oficial; AprovAura no ve los datos de tu tarjeta.',
              );
    }
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.t,
    required this.option,
    required this.selected,
    required this.onTap,
    this.badge,
  });
  final PortalStrings t;
  final _PlanOption option;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final annual = option.plan == PayPlan.annual;
    return Semantics(
      button: true,
      selected: selected,
      child: PaywallCard(
        highlighted: selected,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (badge != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: c.auraViolet.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    // Sempre uma linha só: encolhe a fonte em telas estreitas em vez de quebrar.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        badge!,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? c.primary : c.textHint,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        annual
                            ? t(
                                'Premium anual',
                                'Annual Premium',
                                'Premium anual',
                              )
                            : t(
                                'Premium mensal',
                                'Monthly Premium',
                                'Premium mensual',
                              ),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      Text(
                        annual
                            ? t(
                                'Cobrança uma vez por ano',
                                'Billed once a year',
                                'Cobro una vez al año',
                              )
                            : t(
                                'Cobrança todo mês',
                                'Billed monthly',
                                'Cobro mensual',
                              ),
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      option.label,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                    Text(
                      annual
                          ? t('/ano', '/year', '/año')
                          : t('/mês', '/month', '/mes'),
                      style: TextStyle(fontSize: 12, color: c.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MethodPicker extends StatelessWidget {
  const _MethodPicker({
    required this.t,
    required this.method,
    required this.onChanged,
    this.pixUnavailable = false,
  });
  final PortalStrings t;
  final String method;
  final bool pixUnavailable;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget tile(String id, String title, String sub) => PaywallCard(
      highlighted: method == id,
      onTap: () => onChanged(id),
      child: Row(
        children: [
          Icon(
            method == id ? Icons.radio_button_checked : Icons.radio_button_off,
            color: method == id ? c.primary : c.textHint,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
                Text(
                  sub,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Column(
      children: [
        tile(
          'card',
          t('Cartão (recorrente)', 'Card (recurring)', 'Tarjeta (recurrente)'),
          t(
            'Renova sozinho até você cancelar.',
            'Renews by itself until you cancel.',
            'Se renueva solo hasta que canceles.',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (pixUnavailable)
          Opacity(
            opacity: 0.6,
            child: IgnorePointer(
              child: tile(
                'pix',
                t('Pix (avulso)', 'Pix (one-time)', 'Pix (único)'),
                t(
                  'Pix temporariamente indisponível, use cartão.',
                  'Pix temporarily unavailable, use card.',
                  'Pix temporalmente no disponible, usa tarjeta.',
                ),
              ),
            ),
          )
        else
          tile(
            'pix',
            t('Pix (avulso)', 'Pix (one-time)', 'Pix (único)'),
            t(
              'Paga uma vez, sem renovação automática.',
              'Pay once, no automatic renewal.',
              'Pagas una vez, sin renovación automática.',
            ),
          ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.colors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: context.colors.warning.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 20, color: context.colors.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14.5,
                height: 1.35,
                color: context.colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PendingCharge extends StatelessWidget {
  const _PendingCharge({
    required this.t,
    required this.charge,
    required this.options,
    required this.cubit,
  });
  final PortalStrings t;
  final PixCharge charge;
  final List<_PlanOption> options;
  final PaymentsCubit cubit;

  @override
  Widget build(BuildContext context) {
    final label = t.money(charge.amountCents);
    final name = charge.plan == PayPlan.annual
        ? t('Premium anual', 'Annual Premium', 'Premium anual')
        : t('Premium mensal', 'Monthly Premium', 'Premium mensual');
    if (charge.method == 'pix') {
      return PaywallCard(
        child: PixPaymentPanel(
          charge: charge,
          planName: name,
          priceLabel: label,
          onCheck: cubit.checkCharge,
          onNewCharge: () => unawaited(cubit.createCharge(charge.plan, 'pix')),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t(
            'Finalize no Mercado Pago',
            'Finish on Mercado Pago',
            'Finaliza en Mercado Pago',
          ),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('$name · $label', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Text(
          t(
            'Conclua a assinatura no checkout oficial do Mercado Pago. Depois, volte aqui e toque em verificar: o acesso só é liberado quando o servidor confirmar.',
            'Finish the subscription on the official Mercado Pago checkout. Then come back and tap check: access is only released once the server confirms.',
            'Completa la suscripción en el checkout oficial de Mercado Pago. Luego vuelve aquí y toca verificar: el acceso solo se libera cuando el servidor lo confirme.',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (charge.checkoutUrl != null)
          AuraGlowButton(
            label: t('Abrir checkout', 'Open checkout', 'Abrir checkout'),
            onPressed: () =>
                unawaited(openExternalLink(context, charge.checkoutUrl!)),
          ),
        TextButton(
          onPressed: () => unawaited(cubit.checkCharge()),
          child: Text(
            t(
              'Já concluí — verificar',
              'I finished — check',
              'Ya terminé — verificar',
            ),
          ),
        ),
      ],
    );
  }
}

/// Troca o paywall por "Minha assinatura" (a volta devolve ao Perfil).
class _GoToMySubscription extends StatefulWidget {
  const _GoToMySubscription();
  @override
  State<_GoToMySubscription> createState() => _GoToMySubscriptionState();
}

class _GoToMySubscriptionState extends State<_GoToMySubscription> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pushReplacement('/minha-assinatura');
    });
  }

  @override
  Widget build(BuildContext context) => const PaywallLoading();
}
