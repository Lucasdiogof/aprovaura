import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/portal/data/portal_api.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';
import 'package:aura/features/portal/presentation/widgets/portal_widgets.dart';

num _n(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;

String _brl(dynamic v) => v == null ? '—' : 'R\$ ${_n(v).toStringAsFixed(2)}';

String _pct(num part, num whole) =>
    whole <= 0 ? '—' : '${(part * 100 / whole).toStringAsFixed(1)}%';

/// Resultado das campanhas pagas, só com números agregados (nenhum dado de pessoa). Investimento, impressões e
/// cliques são lançados aqui a partir do Gerenciador de Anúncios; o resto vem do app (Install Referrer).
class CampaignsPage extends StatefulWidget {
  const CampaignsPage({super.key});
  @override
  State<CampaignsPage> createState() => _CampaignsPageState();
}

class _CampaignsPageState extends State<CampaignsPage> {
  final _campaign = TextEditingController(text: 'apv01');
  final _creative = TextEditingController();
  final _day = TextEditingController(text: _today());
  final _spend = TextEditingController();
  final _impr = TextEditingController();
  final _clicks = TextEditingController();
  bool _busy = false;

  static String _today() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    for (final c in [_campaign, _creative, _day, _spend, _impr, _clicks]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(PortalApi api, Future<void> Function() reload) async {
    final t = PortalStrings.read(context);
    final day = DateTime.tryParse(_day.text.trim());
    final spend = double.tryParse(_spend.text.trim().replaceAll(',', '.'));
    final impr = int.tryParse(_impr.text.trim());
    final clicks = int.tryParse(_clicks.text.trim());
    if (day == null || spend == null || impr == null || clicks == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              'Confira data (AAAA-MM-DD), investimento, impressões e cliques.',
              'Check date (YYYY-MM-DD), spend, impressions and clicks.',
              'Revise fecha (AAAA-MM-DD), inversión, impresiones y clics.',
            ),
          ),
        ),
      );
      return;
    }
    setState(() => _busy = true);
    final ok = await runAction(
      context,
      () => api.saveCampaignMetrics(
        campaign: _campaign.text.trim(),
        creative: _creative.text.trim(),
        day: day,
        spend: spend,
        impressions: impr,
        clicks: clicks,
      ),
      success: t('Números salvos.', 'Figures saved.', 'Cifras guardadas.'),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) await reload();
  }

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    final api = context.read<PortalApi>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(
          title: t('Campanhas pagas', 'Paid campaigns', 'Campañas pagas'),
          subtitle: t(
            'Números agregados por criativo. Nada aqui identifica estudantes.',
            'Aggregate figures by creative. Nothing here identifies students.',
            'Cifras agregadas por creativo. Nada aquí identifica estudiantes.',
          ),
        ),
        Loader<Map<String, dynamic>>(
          loader: api.campaignReport,
          builder: (context, d, reload) {
            final rows = [
              for (final r in (d['creatives'] as List? ?? const []))
                Map<String, dynamic>.from(r as Map),
            ];
            num sum(String k) => rows.fold<num>(0, (a, r) => a + _n(r[k]));
            final spend = sum('spend_brl');
            final inst = sum('installs');
            final sign = sum('signups');
            final act = sum('active_students');
            String cost(num v) => v <= 0 ? '—' : _brl(spend / v);
            // Sem lançamento da Meta (tudo zero) ou sem linhas, mostra "—": ausência de dado não é desempenho zero.
            final hasMetrics =
                spend > 0 || sum('impressions') > 0 || sum('clicks') > 0;
            final hasRows = rows.isNotEmpty;
            String cnt(num v, bool ok) => ok ? t.number(v) : '—';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final c in [
                      (
                        t('Investimento', 'Spend', 'Inversión'),
                        hasMetrics ? _brl(spend) : '—',
                        LucideIcons.wallet,
                      ),
                      (
                        t('Impressões', 'Impressions', 'Impresiones'),
                        cnt(sum('impressions'), hasMetrics),
                        LucideIcons.eye,
                      ),
                      (
                        t('Cliques', 'Clicks', 'Clics'),
                        cnt(sum('clicks'), hasMetrics),
                        LucideIcons.mousePointerClick,
                      ),
                      (
                        t(
                          'Instalações atribuídas',
                          'Attributed installs',
                          'Instalaciones atribuidas',
                        ),
                        cnt(inst, hasRows),
                        LucideIcons.download,
                      ),
                      (
                        t('Cadastros', 'Sign-ups', 'Registros'),
                        cnt(sign, hasRows),
                        LucideIcons.userPlus,
                      ),
                      (
                        t(
                          'Estudantes ativos',
                          'Active students',
                          'Estudiantes activos',
                        ),
                        cnt(act, hasRows),
                        LucideIcons.graduationCap,
                      ),
                      (
                        t('Retenção D1', 'D1 retention', 'Retención D1'),
                        _pct(sum('d1'), inst),
                        LucideIcons.repeat,
                      ),
                      (
                        t('Retenção D7', 'D7 retention', 'Retención D7'),
                        _pct(sum('d7'), inst),
                        LucideIcons.repeat,
                      ),
                      (
                        t('Retenção D30', 'D30 retention', 'Retención D30'),
                        _pct(sum('d30'), inst),
                        LucideIcons.repeat,
                      ),
                      (
                        t(
                          'Custo por instalação',
                          'Cost per install',
                          'Costo por instalación',
                        ),
                        cost(inst),
                        LucideIcons.badgeDollarSign,
                      ),
                      (
                        t(
                          'Custo por cadastro',
                          'Cost per sign-up',
                          'Costo por registro',
                        ),
                        cost(sign),
                        LucideIcons.badgeDollarSign,
                      ),
                      (
                        t(
                          'Custo por estudante ativo',
                          'Cost per active student',
                          'Costo por estudiante activo',
                        ),
                        cost(act),
                        LucideIcons.badgeDollarSign,
                      ),
                      (
                        t(
                          'Viram o paywall',
                          'Saw the paywall',
                          'Vieron el paywall',
                        ),
                        cnt(sum('paywall_views'), hasRows),
                        LucideIcons.lock,
                      ),
                      (
                        t(
                          'Assinantes (compra validada)',
                          'Subscribers (validated purchase)',
                          'Suscriptores (compra validada)',
                        ),
                        cnt(sum('subscribers'), hasRows),
                        LucideIcons.crown,
                      ),
                      (
                        t(
                          'Custo por assinante',
                          'Cost per subscriber',
                          'Costo por suscriptor',
                        ),
                        cost(sum('subscribers')),
                        LucideIcons.badgeDollarSign,
                      ),
                    ])
                      SizedBox(
                        width: isNarrow(context) ? double.infinity : 220,
                        child: StatCard(label: c.$1, value: c.$2, icon: c.$3),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t(
                          'Desempenho por criativo',
                          'Performance by creative',
                          'Rendimiento por creativo',
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (rows.isEmpty)
                        EmptyState(
                          icon: LucideIcons.megaphone,
                          message: t(
                            'Ainda sem dados. Lance o investimento abaixo e aguarde as primeiras instalações atribuídas.',
                            'No data yet. Enter spend below and wait for the first attributed installs.',
                            'Aún sin datos. Registre la inversión abajo y espere las primeras instalaciones atribuidas.',
                          ),
                        )
                      else
                        PortalTable(
                          columns: [
                            PortalColumn(
                              t('Criativo', 'Creative', 'Creativo'),
                              flex: 2,
                            ),
                            PortalColumn(t('Invest.', 'Spend', 'Inv.')),
                            PortalColumn(t('Impr.', 'Impr.', 'Impr.')),
                            PortalColumn(t('Cliques', 'Clicks', 'Clics')),
                            PortalColumn(t('Inst.', 'Inst.', 'Inst.')),
                            PortalColumn(t('Cad.', 'Sign.', 'Reg.')),
                            PortalColumn(t('Ativos', 'Active', 'Activos')),
                            const PortalColumn('D1'),
                            const PortalColumn('D7'),
                            const PortalColumn('D30'),
                            PortalColumn(
                              t('R\$/inst.', '\$/inst.', '\$/inst.'),
                            ),
                            PortalColumn(t('R\$/cad.', '\$/sign.', '\$/reg.')),
                            PortalColumn(
                              t('R\$/ativo', '\$/active', '\$/activo'),
                            ),
                          ],
                          rows: [
                            for (final r in rows)
                              [
                                Text(
                                  '${r['campaign']} / ${(r['creative'] as String).isEmpty ? '—' : r['creative']}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  _n(r['spend_brl']) +
                                              _n(r['impressions']) +
                                              _n(r['clicks']) >
                                          0
                                      ? _brl(r['spend_brl'])
                                      : '—',
                                ),
                                Text(
                                  _n(r['spend_brl']) +
                                              _n(r['impressions']) +
                                              _n(r['clicks']) >
                                          0
                                      ? t.number(_n(r['impressions']))
                                      : '—',
                                ),
                                Text(
                                  _n(r['spend_brl']) +
                                              _n(r['impressions']) +
                                              _n(r['clicks']) >
                                          0
                                      ? t.number(_n(r['clicks']))
                                      : '—',
                                ),
                                Text(t.number(_n(r['installs']))),
                                Text(t.number(_n(r['signups']))),
                                Text(t.number(_n(r['active_students']))),
                                Text(_pct(_n(r['d1']), _n(r['installs']))),
                                Text(_pct(_n(r['d7']), _n(r['installs']))),
                                Text(_pct(_n(r['d30']), _n(r['installs']))),
                                Text(_brl(r['cost_per_install'])),
                                Text(_brl(r['cost_per_signup'])),
                                Text(_brl(r['cost_per_active_student'])),
                              ],
                          ],
                        ),
                      const SizedBox(height: 8),
                      Text(
                        t(
                          'Instalação atribuída = primeira abertura de quem veio do anúncio (somente Android). Estudante ativo = 10 questões respondidas. Retenção = abriu o app exatamente no dia 1, 7 ou 30 após instalar.',
                          'Attributed install = first open by someone who came from the ad (Android only). Active student = 10 questions answered. Retention = opened the app exactly 1, 7 or 30 days after install.',
                          'Instalación atribuida = primera apertura de quien vino del anuncio (solo Android). Estudiante activo = 10 preguntas respondidas. Retención = abrió la app exactamente 1, 7 o 30 días tras instalar.',
                        ),
                        style: TextStyle(
                          fontSize: 11,
                          color: context.colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t(
                          'Lançar números do Gerenciador de Anúncios',
                          'Enter Ads Manager figures',
                          'Registrar cifras del Administrador de Anuncios',
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Field(
                        label: t('Campanha', 'Campaign', 'Campaña'),
                        controller: _campaign,
                        hint: 'apv01',
                      ),
                      Field(
                        label: t('Criativo', 'Creative', 'Creativo'),
                        controller: _creative,
                        hint: 'cr01',
                      ),
                      Field(
                        label: t(
                          'Dia (AAAA-MM-DD)',
                          'Day (YYYY-MM-DD)',
                          'Día (AAAA-MM-DD)',
                        ),
                        controller: _day,
                      ),
                      Field(
                        label: t(
                          'Investimento (R\$)',
                          'Spend (BRL)',
                          'Inversión (BRL)',
                        ),
                        controller: _spend,
                        keyboard: TextInputType.number,
                      ),
                      Field(
                        label: t('Impressões', 'Impressions', 'Impresiones'),
                        controller: _impr,
                        keyboard: TextInputType.number,
                      ),
                      Field(
                        label: t('Cliques', 'Clicks', 'Clics'),
                        controller: _clicks,
                        keyboard: TextInputType.number,
                      ),
                      FilledButton(
                        onPressed: _busy ? null : () => _save(api, reload),
                        child: Text(t('Salvar', 'Save', 'Guardar')),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
