import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/shared/utils/validators.dart';
import 'package:aura/features/portal/data/portal_api.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';
import 'package:aura/features/portal/presentation/widgets/portal_widgets.dart';

String partnerStatusLabel(PortalStrings t, String s) => switch (s) {
  'active' => t('Ativo', 'Active', 'Activo'),
  'pending' => t('Pendente', 'Pending', 'Pendiente'),
  'suspended' => t('Suspenso', 'Suspended', 'Suspendido'),
  'ended' => t('Encerrado', 'Ended', 'Terminado'),
  _ => s,
};

Tone partnerTone(String s) => switch (s) {
  'active' => Tone.good,
  'pending' || 'suspended' => Tone.warn,
  _ => Tone.bad,
};

String referralLink(String code) => 'https://aprovaura.lucksrei.com/?ref=$code';

/// Botões da página/diálogos: largura do texto, altura única dos controles.
const _kBtnSize = Size(0, kControlH);
const _kDialogW = 480.0;
final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Rascunho do método de recebimento (Pix OU conta bancária) usado nos dois formulários.
/// Só confere o que falta; formato, CPF/CNPJ e tipo da chave são validados no servidor.
class _PayoutDraft {
  String method = ''; // '' = não informar agora, 'pix', 'bank'
  String accType = 'checking';
  final pix = TextEditingController(),
      bank = TextEditingController(),
      agency = TextEditingController(),
      account = TextEditingController(),
      digit = TextEditingController(),
      holder = TextEditingController(),
      doc = TextEditingController();

  void dispose() {
    for (final c in [pix, bank, agency, account, digit, holder, doc]) {
      c.dispose();
    }
  }

  void load(Map<String, dynamic> d) {
    method = '${d['method'] ?? ''}';
    pix.text = '${d['pix_key'] ?? ''}';
    final b = d['bank'];
    if (b is Map) {
      bank.text = '${b['bank'] ?? ''}';
      agency.text = '${b['agency'] ?? ''}';
      account.text = '${b['account'] ?? ''}';
      digit.text = '${b['account_digit'] ?? ''}';
      accType = '${b['account_type'] ?? 'checking'}';
      holder.text = '${b['holder_name'] ?? ''}';
      doc.text = '${b['holder_doc'] ?? ''}';
    }
  }

  /// Texto do que falta, ou null se está completo.
  String? problem(PortalStrings t) {
    final missing = t(
      'Preencha todos os campos do método escolhido.',
      'Fill in every field of the chosen method.',
      'Completa todos los campos del método elegido.',
    );
    if (method == 'pix') return pix.text.trim().isEmpty ? missing : null;
    if (method == 'bank') {
      return [
            bank,
            agency,
            account,
            digit,
            holder,
            doc,
          ].any((c) => c.text.trim().isEmpty)
          ? missing
          : null;
    }
    return null;
  }

  /// Objeto aceito pelo servidor (`_apply_payout`); método vazio = limpar (no cadastro novo, o servidor ignora).
  Map<String, dynamic> toJson() => switch (method) {
    'pix' => {'method': 'pix', 'pix_key': pix.text.trim()},
    'bank' => {
      'method': 'bank',
      'bank': bank.text.trim(),
      'agency': agency.text.trim(),
      'account': account.text.trim(),
      'account_digit': digit.text.trim(),
      'account_type': accType,
      'holder_name': holder.text.trim(),
      'holder_doc': doc.text.trim(),
    },
    _ => {'method': 'none'},
  };
}

List<Widget> _payoutFields(
  PortalStrings t,
  _PayoutDraft d,
  VoidCallback refresh, {
  String? error,
}) {
  Widget gap(Widget w) =>
      Padding(padding: const EdgeInsets.only(bottom: 12), child: w);
  return [
    gap(
      Select<String>(
        label: t('Método de recebimento', 'Payout method', 'Método de cobro'),
        value: d.method,
        items: {
          '': t('Não informar agora', 'Not now', 'No informar ahora'),
          'pix': 'Pix',
          'bank': t('Conta bancária', 'Bank account', 'Cuenta bancaria'),
        },
        onChanged: (v) {
          d.method = v;
          refresh();
        },
      ),
    ),
    if (d.method == 'pix')
      _Input(
        label: t('Chave Pix', 'Pix key', 'Clave Pix'),
        hint: t(
          'CPF, CNPJ, e-mail, telefone ou chave aleatória',
          'CPF, CNPJ, e-mail, phone or random key',
          'CPF, CNPJ, correo, teléfono o clave aleatoria',
        ),
        controller: d.pix,
        error: error,
      ),
    if (d.method == 'bank') ...[
      _Input(
        label: t('Banco', 'Bank', 'Banco'),
        hint: '260 - Nubank',
        controller: d.bank,
      ),
      _Input(
        label: t('Agência', 'Branch', 'Agencia'),
        controller: d.agency,
        keyboard: TextInputType.number,
      ),
      _Input(
        label: t('Conta', 'Account', 'Cuenta'),
        controller: d.account,
        keyboard: TextInputType.number,
      ),
      _Input(
        label: t('Dígito da conta', 'Account digit', 'Dígito de la cuenta'),
        controller: d.digit,
      ),
      gap(
        Select<String>(
          label: t('Tipo de conta', 'Account type', 'Tipo de cuenta'),
          value: d.accType,
          items: {
            'checking': t('Corrente', 'Checking', 'Corriente'),
            'savings': t('Poupança', 'Savings', 'Ahorros'),
            'payment': t('Pagamento', 'Payment', 'Pago'),
          },
          onChanged: (v) {
            d.accType = v;
            refresh();
          },
        ),
      ),
      _Input(
        label: t(
          'Nome do titular',
          'Account holder name',
          'Nombre del titular',
        ),
        controller: d.holder,
      ),
      _Input(
        label: t(
          'CPF/CNPJ do titular',
          'Holder CPF/CNPJ',
          'CPF/CNPJ del titular',
        ),
        hint: t(
          'Pode ser outra pessoa',
          'May be someone else',
          'Puede ser otra persona',
        ),
        controller: d.doc,
        keyboard: TextInputType.number,
        error: error,
      ),
    ],
  ];
}

String _invalidPct(PortalStrings t) => t(
  'Informe um percentual entre 0 e 100.',
  'Enter a percentage between 0 and 100.',
  'Indica un porcentaje entre 0 y 100.',
);

/// Campo de diálogo com mensagem de erro inline.
class _Input extends StatelessWidget {
  const _Input({
    required this.label,
    required this.controller,
    this.error,
    this.hint,
    this.keyboard,
  });
  final String label;
  final TextEditingController controller;
  final String? error;
  final String? hint;
  final TextInputType? keyboard;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: error,
        isDense: true,
      ),
    ),
  );
}

class _FormSection extends StatelessWidget {
  const _FormSection(this.title, this.children);
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            color: context.colors.primary,
          ),
        ),
        const SizedBox(height: 4),
        Divider(height: 16, color: context.colors.border),
        ...children,
      ],
    ),
  );
}

class _DialogFrame extends StatelessWidget {
  const _DialogFrame({
    required this.title,
    required this.children,
    required this.busy,
    required this.actionLabel,
    required this.onSubmit,
  });
  final String title;
  final List<Widget> children;
  final bool busy;
  final String actionLabel;
  final VoidCallback onSubmit;
  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: _kDialogW,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: children,
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      actions: [
        TextButton(
          style: TextButton.styleFrom(minimumSize: _kBtnSize),
          onPressed: busy ? null : () => Navigator.pop(context, false),
          child: Text(t('Cancelar', 'Cancel', 'Cancelar')),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: _kBtnSize),
          onPressed: busy ? null : onSubmit,
          child: Text(actionLabel),
        ),
      ],
    );
  }
}

class TeachersPage extends StatefulWidget {
  const TeachersPage({super.key});
  @override
  State<TeachersPage> createState() => _TeachersPageState();
}

class _TeachersPageState extends State<TeachersPage> {
  static const _limit = 25;
  String _search = '';
  String _status = '';
  int _offset = 0;
  int _reload = 0;

  Future<void> _create(PortalApi api) async {
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => _CreateDialog(api: api),
    );
    if (done == true) setState(() => _reload++);
  }

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    final api = context.read<PortalApi>();
    final c = context.colors;
    Widget newButton() => ElevatedButton.icon(
      style: ElevatedButton.styleFrom(minimumSize: _kBtnSize),
      onPressed: () => _create(api),
      icon: const Icon(LucideIcons.userPlus, size: 18),
      label: Text(t('Novo professor', 'New teacher', 'Nuevo profesor')),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(
          title: t(
            'Professores parceiros',
            'Partner teachers',
            'Profesores asociados',
          ),
          actions: [newButton()],
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FilterBar(
                children: [
                  SearchBox(
                    hint: t(
                      'Nome, e-mail ou código',
                      'Name, e-mail or code',
                      'Nombre, correo o código',
                    ),
                    onChanged: (v) => setState(() {
                      _search = v;
                      _offset = 0;
                    }),
                  ),
                  Select<String>(
                    label: t('Situação', 'Status', 'Estado'),
                    value: _status,
                    items: {
                      '': t('Todos', 'All', 'Todos'),
                      'active': t('Ativos', 'Active', 'Activos'),
                      'suspended': t('Suspensos', 'Suspended', 'Suspendidos'),
                      'ended': t('Encerrados', 'Ended', 'Terminados'),
                      'pending': t('Pendentes', 'Pending', 'Pendientes'),
                    },
                    onChanged: (v) => setState(() {
                      _status = v;
                      _offset = 0;
                    }),
                  ),
                ],
              ),
              Loader<Map<String, dynamic>>(
                loader: () => api.partners(
                  search: _search.isEmpty ? null : _search,
                  status: _status.isEmpty ? null : _status,
                  limit: _limit,
                  offset: _offset,
                ),
                keys: [_search, _status, _offset, _reload],
                builder: (context, d, _) {
                  final rows = (d['rows'] as List)
                      .map((e) => Map<String, dynamic>.from(e as Map))
                      .toList();
                  if (rows.isEmpty) {
                    final filtered = _search.isNotEmpty || _status.isNotEmpty;
                    return EmptyState(
                      icon: LucideIcons.graduationCap,
                      message: filtered
                          ? t(
                              'Nenhum professor encontrado com esses filtros.',
                              'No teachers match these filters.',
                              'Ningún profesor coincide con estos filtros.',
                            )
                          : t(
                              'Nenhum professor cadastrado ainda.',
                              'No teachers registered yet.',
                              'Aún no hay profesores registrados.',
                            ),
                      action: filtered ? null : newButton(),
                    );
                  }
                  return Column(
                    children: [
                      PortalTable(
                        columns: [
                          PortalColumn(
                            t('Professor', 'Teacher', 'Profesor'),
                            flex: 4,
                          ),
                          PortalColumn(
                            t('Situação', 'Status', 'Estado'),
                            flex: 2,
                          ),
                          PortalColumn(t('Código', 'Code', 'Código'), flex: 2),
                          PortalColumn(t('Alunos', 'Students', 'Alumnos')),
                          PortalColumn(t('Comissão', 'Commission', 'Comisión')),
                          PortalColumn(
                            t(
                              'Saldo pendente',
                              'Pending balance',
                              'Saldo pendiente',
                            ),
                            flex: 2,
                          ),
                        ],
                        onTap: (i) => portalGo(
                          context,
                          '/partners/teachers/${rows[i]['id']}',
                        ),
                        rows: [
                          for (final r in rows)
                            [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${r['display_name']}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '${r['email']}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              StatusBadge(
                                partnerStatusLabel(t, '${r['status']}'),
                                tone: partnerTone('${r['status']}'),
                              ),
                              Text(
                                '${r['referral_code']}',
                                style: const TextStyle(
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              Text(t.number(r['students'] as num)),
                              Text(t.bps(r['commission_bps'] as num)),
                              Text(t.money(r['balance_cents'] as num)),
                            ],
                        ],
                      ),
                      Pager(
                        total: (d['total'] as num).toInt(),
                        offset: _offset,
                        limit: _limit,
                        onPage: (o) => setState(() => _offset = o),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CreateDialog extends StatefulWidget {
  const _CreateDialog({required this.api});
  final PortalApi api;
  @override
  State<_CreateDialog> createState() => _CreateDialogState();
}

class _CreateDialogState extends State<_CreateDialog> {
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _user = TextEditingController();
  final _code = TextEditingController();
  final _bps = TextEditingController();
  final _payout = _PayoutDraft();
  bool _busy = false;
  String? _emailErr, _nameErr, _userErr, _bpsErr, _pixErr;

  @override
  void dispose() {
    for (final c in [_email, _name, _user, _code, _bps]) {
      c.dispose();
    }
    _payout.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final t = PortalStrings.read(context);
    final email = _email.text.trim().toLowerCase();
    final name = _name.text.trim();
    final username = _user.text.trim();
    final pct = _bps.text.trim().isEmpty
        ? null
        : double.tryParse(_bps.text.trim().replaceAll(',', '.'));
    setState(() {
      _emailErr = _emailRe.hasMatch(email)
          ? null
          : t(
              'Informe um e-mail válido.',
              'Enter a valid e-mail.',
              'Indica un correo válido.',
            );
      _nameErr = name.length >= 2
          ? null
          : t(
              'Informe o nome (mínimo 2 letras).',
              'Enter the name (at least 2 letters).',
              'Indica el nombre (mínimo 2 letras).',
            );
      _userErr = usernameProblem(username) == null
          ? null
          : t(
              'Use 3 a 20 letras, números, ponto ou _.',
              'Use 3 to 20 letters, numbers, dot or _.',
              'Usa 3 a 20 letras, números, punto o _.',
            );
      _bpsErr =
          _bps.text.trim().isNotEmpty && (pct == null || pct < 0 || pct > 100)
          ? _invalidPct(t)
          : null;
      _pixErr = _payout.problem(t);
    });
    if (_emailErr != null ||
        _nameErr != null ||
        _userErr != null ||
        _bpsErr != null ||
        _pixErr != null)
      return;
    final ok = await confirmDialog(
      context,
      title: t(
        'Cadastrar professor?',
        'Register teacher?',
        '¿Registrar profesor?',
      ),
      message: t(
        'Se o e-mail já tem conta, ela será reutilizada sem alterar a senha. Se não tiver, uma conta é criada e o professor recebe um e-mail com um botão para criar a própria senha.',
        'If the e-mail already has an account it is reused without changing the password. Otherwise an account is created and the teacher gets an e-mail with a button to create their own password.',
        'Si el correo ya tiene cuenta, se reutiliza sin cambiar la contraseña. Si no, se crea una cuenta y el profesor recibe un correo con un botón para crear su contraseña.',
      ),
      action: t('Cadastrar', 'Register', 'Registrar'),
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final lang = PortalStrings.read(context).language;
    final done = await runAction(context, () async {
      final r = await widget.api.provisionPartner(
        email: email,
        name: name,
        username: username,
        lang: switch (lang) {
          AppLanguage.english => 'en',
          AppLanguage.spanish => 'es',
          _ => 'pt',
        },
        code: _code.text.trim().isEmpty
            ? null
            : _code.text.trim().toUpperCase(),
        bps: pct == null ? null : (pct * 100).round(),
        payout: _payout.method.isEmpty ? null : _payout.toJson(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            r['created_account'] == true
                ? t(
                    'Professor cadastrado. Enviamos um e-mail para ele definir a senha.',
                    'Teacher registered. We e-mailed them to set a password.',
                    'Profesor registrado. Le enviamos un correo para definir su contraseña.',
                  )
                : t(
                    'Professor cadastrado com a conta existente.',
                    'Teacher registered with the existing account.',
                    'Profesor registrado con la cuenta existente.',
                  ),
          ),
        ),
      );
    });
    if (!mounted) return;
    if (done) {
      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    return _DialogFrame(
      title: t(
        'Novo professor parceiro',
        'New partner teacher',
        'Nuevo profesor asociado',
      ),
      busy: _busy,
      actionLabel: t('Cadastrar', 'Register', 'Registrar'),
      onSubmit: _submit,
      children: [
        _FormSection(t('Identificação', 'Identification', 'Identificación'), [
          _Input(
            label: t(
              'Nome exibido nas indicações',
              'Name shown in referrals',
              'Nombre mostrado en referidos',
            ),
            controller: _name,
            error: _nameErr,
          ),
          _Input(
            label: t(
              'Nome de usuário (o professor pode alterar depois)',
              'Username (the teacher can change it later)',
              'Nombre de usuario (el profesor puede cambiarlo después)',
            ),
            controller: _user,
            error: _userErr,
            hint: 'professor.nome',
          ),
        ]),
        _FormSection(
          t('Dados de acesso', 'Access details', 'Datos de acceso'),
          [
            _Input(
              label: 'E-mail',
              controller: _email,
              error: _emailErr,
              keyboard: TextInputType.emailAddress,
            ),
          ],
        ),
        _FormSection(
          t(
            'Parceria e indicação',
            'Partnership and referral',
            'Alianza y referidos',
          ),
          [
            _Input(
              label: t(
                'Comissão % (vazio = padrão)',
                'Commission % (empty = default)',
                'Comisión % (vacío = predeterminada)',
              ),
              controller: _bps,
              error: _bpsErr,
              keyboard: TextInputType.number,
            ),
            _Input(
              label: t(
                'Código de indicação (opcional)',
                'Referral code (optional)',
                'Código de referencia (opcional)',
              ),
              controller: _code,
              hint: 'AB12CD',
            ),
          ],
        ),
        _FormSection(
          t(
            'Dados financeiros (opcional)',
            'Financial details (optional)',
            'Datos financieros (opcional)',
          ),
          [..._payoutFields(t, _payout, () => setState(() {}), error: _pixErr)],
        ),
      ],
    );
  }
}

class TeacherDetailPage extends StatefulWidget {
  const TeacherDetailPage({required this.partnerId, super.key});
  final String partnerId;
  @override
  State<TeacherDetailPage> createState() => _TeacherDetailPageState();
}

class _TeacherDetailPageState extends State<TeacherDetailPage> {
  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    final api = context.read<PortalApi>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => portalGo(context, '/partners/teachers'),
            icon: const Icon(LucideIcons.arrowLeft, size: 18),
            label: Text(t('Professores', 'Teachers', 'Profesores')),
          ),
        ),
        Loader<Map<String, dynamic>>(
          loader: () => api.partner(widget.partnerId),
          keys: [widget.partnerId],
          builder: (context, d, reload) =>
              _TeacherBody(api: api, data: d, reload: reload),
        ),
      ],
    );
  }
}

class _TeacherBody extends StatelessWidget {
  const _TeacherBody({
    required this.api,
    required this.data,
    required this.reload,
  });
  final PortalApi api;
  final Map<String, dynamic> data;
  final Future<void> Function() reload;

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    final c = context.colors;
    final p = Map<String, dynamic>.from(data['partner'] as Map);
    final st = Map<String, dynamic>.from(data['stats'] as Map);
    final students = (data['students'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final history = (data['history'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final status = '${p['status']}';
    final link = referralLink('${p['referral_code']}');
    final hintStyle = TextStyle(fontSize: 12, color: c.muted);

    Future<void> setStatus(String s, String title, String msg) async {
      final ok = await confirmDialog(
        context,
        title: title,
        message: msg,
        action: t('Confirmar', 'Confirm', 'Confirmar'),
        danger: s != 'active',
      );
      if (!ok || !context.mounted) return;
      if (await runAction(
        context,
        () => api.updatePartner('${p['id']}', {'status': s}),
        success: t(
          'Situação atualizada.',
          'Status updated.',
          'Estado actualizado.',
        ),
      )) {
        await reload();
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(
          title: '${p['display_name']}',
          subtitle: '${p['email']}',
          actions: [
            StatusBadge(
              partnerStatusLabel(t, status),
              tone: partnerTone(status),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: _kBtnSize),
              onPressed: () async {
                final done = await showDialog<bool>(
                  context: context,
                  builder: (_) => _EditDialog(api: api, partner: p),
                );
                if (done == true) await reload();
              },
              child: Text(t('Editar', 'Edit', 'Editar')),
            ),
            if (status == 'active')
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: _kBtnSize),
                onPressed: () => setStatus(
                  'ended',
                  t(
                    'Encerrar parceria?',
                    'End partnership?',
                    '¿Terminar alianza?',
                  ),
                  t(
                    'O professor sai da lista de indicações, perde o Premium de professor e não gera novas comissões. Comissões, repasses, conta e histórico são preservados.',
                    'The teacher leaves the referral list, loses teacher Premium and earns no new commissions. Commissions, payouts, account and history are preserved.',
                    'El profesor sale de la lista de referidos, pierde el Premium de profesor y no genera nuevas comisiones. Comisiones, pagos, cuenta e historial se conservan.',
                  ),
                ),
                child: Text(
                  t('Encerrar parceria', 'End partnership', 'Terminar alianza'),
                ),
              )
            else
              ElevatedButton(
                style: ElevatedButton.styleFrom(minimumSize: _kBtnSize),
                onPressed: () => setStatus(
                  'active',
                  t(
                    'Reativar parceria?',
                    'Reactivate partnership?',
                    '¿Reactivar alianza?',
                  ),
                  t(
                    'O professor volta à lista de indicações e recebe Premium de professor.',
                    'The teacher returns to the referral list and gets teacher Premium.',
                    'El profesor vuelve a la lista de referidos y recibe Premium de profesor.',
                  ),
                ),
                child: Text(t('Reativar', 'Reactivate', 'Reactivar')),
              ),
          ],
        ),
        Panel(
          title: t('Parceria', 'Partnership', 'Alianza'),
          child: Column(
            children: [
              KeyValue(
                t('Situação', 'Status', 'Estado'),
                Align(
                  alignment: Alignment.centerLeft,
                  child: StatusBadge(
                    partnerStatusLabel(t, status),
                    tone: partnerTone(status),
                  ),
                ),
              ),
              KeyValue(
                t(
                  'Comissão individual',
                  'Individual commission',
                  'Comisión individual',
                ),
                Text(t.bps(p['commission_bps'] as num)),
              ),
              KeyValue(
                t('Início', 'Started', 'Inicio'),
                Text(t.dateOf(p['started_at'])),
              ),
              if (p['ended_at'] != null)
                KeyValue(
                  t('Encerramento', 'Ended', 'Terminada'),
                  Text(t.dateOf(p['ended_at'])),
                ),
              KeyValue(
                t('Conta (usuário)', 'Account (user)', 'Cuenta (usuario)'),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () =>
                        portalGo(context, '/partners/users/${p['user_id']}'),
                    child: Text(
                      t('Abrir conta', 'Open account', 'Abrir cuenta'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: kCardGap),
        Panel(
          title: t('Indicação', 'Referral', 'Referidos'),
          child: Column(
            children: [
              KeyValue(
                t(
                  'Código de indicação',
                  'Referral code',
                  'Código de referencia',
                ),
                Text(
                  '${p['referral_code']}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              KeyValue(
                t('Link de indicação', 'Referral link', 'Enlace de referencia'),
                Row(
                  children: [
                    Expanded(child: SelectableText(link)),
                    IconButton(
                      tooltip: t('Copiar', 'Copy', 'Copiar'),
                      icon: const Icon(LucideIcons.copy, size: 18),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: link));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                t(
                                  'Link copiado.',
                                  'Link copied.',
                                  'Enlace copiado.',
                                ),
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  t(
                    'Quem abre este link e se cadastra já vê o professor pré-selecionado e pode trocá-lo.',
                    'Whoever opens this link and signs up sees the teacher pre-selected and can change it.',
                    'Quien abre este enlace y se registra ve al profesor preseleccionado y puede cambiarlo.',
                  ),
                  style: hintStyle,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: kCardGap),
        Panel(
          title: t('Financeiro', 'Financial', 'Financiero'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CardGrid(
                minWidth: 170,
                children: [
                  StatCard(
                    label: t(
                      'Faturamento gerado',
                      'Revenue generated',
                      'Facturación generada',
                    ),
                    value: t.money(st['gross_cents'] as num),
                  ),
                  StatCard(
                    label: t('Comissões', 'Commissions', 'Comisiones'),
                    value: t.money(st['commission_cents'] as num),
                  ),
                  StatCard(
                    label: t(
                      'Saldo pendente',
                      'Pending balance',
                      'Saldo pendiente',
                    ),
                    value: t.money(st['balance_cents'] as num),
                  ),
                  StatCard(
                    label: t('Repassado', 'Paid out', 'Pagado'),
                    value: t.money(st['paid_out_cents'] as num),
                  ),
                ],
              ),
              const SizedBox(height: kCardGap),
              KeyValue(
                t('Recebimento', 'Payout', 'Cobro'),
                FutureBuilder<Map<String, dynamic>>(
                  future: api.partnerPayout('${p['id']}'),
                  builder: (_, snap) => Text(
                    snap.hasData
                        ? '${snap.data!['masked'] ?? t('Não cadastrado', 'Not registered', 'No registrado')}'
                        : (snap.hasError ? '—' : '…'),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: kCardGap),
        Panel(
          title: t(
            'Alunos vinculados',
            'Linked students',
            'Alumnos vinculados',
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CardGrid(
                minWidth: 170,
                children: [
                  StatCard(
                    label: t(
                      'Alunos vinculados',
                      'Linked students',
                      'Alumnos vinculados',
                    ),
                    value: t.number(st['students'] as num),
                  ),
                  StatCard(
                    label: t(
                      'Alunos pagantes',
                      'Paying students',
                      'Alumnos de pago',
                    ),
                    value: t.number(st['paying_students'] as num),
                  ),
                ],
              ),
              const SizedBox(height: kCardGap),
              if (students.isEmpty)
                EmptyState(
                  icon: LucideIcons.users,
                  message: t(
                    'Nenhum aluno vinculado.',
                    'No linked students.',
                    'Sin alumnos vinculados.',
                  ),
                )
              else
                PortalTable(
                  columns: [
                    PortalColumn(t('Aluno', 'Student', 'Alumno'), flex: 2),
                    PortalColumn(
                      t('Vinculado em', 'Linked on', 'Vinculado el'),
                    ),
                    PortalColumn(t('Origem', 'Source', 'Origen')),
                  ],
                  onTap: (i) =>
                      portalGo(context, '/partners/users/${students[i]['id']}'),
                  rows: [
                    for (final s in students)
                      [
                        Text(
                          '${s['name'] ?? '—'}${s['username'] == null ? '' : ' · @${s['username']}'}',
                        ),
                        Text(t.dateOf(s['linked_at'])),
                        Text('${s['source']}'),
                      ],
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: kCardGap),
        Panel(
          title: t(
            'Histórico da parceria',
            'Partnership history',
            'Historial de la alianza',
          ),
          child: history.isEmpty
              ? EmptyState(
                  icon: LucideIcons.history,
                  message: t('Sem registros.', 'No records.', 'Sin registros.'),
                )
              : Column(
                  children: [
                    for (final h in history)
                      KeyValue(
                        t.dateTimeOf(h['at']),
                        Text('${h['action']} · ${h['actor_name'] ?? '—'}'),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.api, required this.partner});
  final PortalApi api;
  final Map<String, dynamic> partner;
  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final _name = TextEditingController(
    text: '${widget.partner['display_name']}',
  );
  late final _code = TextEditingController(
    text: '${widget.partner['referral_code']}',
  );
  late final _bps = TextEditingController(
    text: ((widget.partner['commission_bps'] as num) / 100).toString(),
  );
  final _payout = _PayoutDraft();
  bool _busy = true; // até carregar os dados de recebimento
  String? _bpsErr, _pixErr;

  @override
  void dispose() {
    for (final c in [_name, _code, _bps]) {
      c.dispose();
    }
    _payout.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    () async {
      try {
        final d = await widget.api.partnerPayout(
          '${widget.partner['id']}',
          full: true,
        );
        if (mounted) setState(() => _payout.load(d));
      } catch (_) {
        if (mounted) Navigator.pop(context, false);
        return;
      }
      if (mounted) setState(() => _busy = false);
    }();
  }

  Future<void> _save() async {
    final t = PortalStrings.read(context);
    final pct = double.tryParse(_bps.text.trim().replaceAll(',', '.'));
    setState(() {
      _bpsErr = pct == null || pct < 0 || pct > 100 ? _invalidPct(t) : null;
      _pixErr = _payout.problem(t);
    });
    if (_bpsErr != null || _pixErr != null) return;
    final ok = await confirmDialog(
      context,
      title: t('Salvar alterações?', 'Save changes?', '¿Guardar cambios?'),
      message: t(
        'Mudanças de comissão e código só valem para pagamentos futuros.',
        'Commission and code changes only apply to future payments.',
        'Los cambios de comisión y código solo valen para pagos futuros.',
      ),
      action: t('Salvar', 'Save', 'Guardar'),
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final done = await runAction(
      context,
      () => widget.api.updatePartner('${widget.partner['id']}', {
        'display_name': _name.text.trim(),
        'referral_code': _code.text.trim().toUpperCase(),
        'commission_bps': (pct! * 100).round(),
        'payout': _payout.toJson(),
      }),
      success: t('Dados salvos.', 'Saved.', 'Datos guardados.'),
    );
    if (!mounted) return;
    if (done) {
      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    return _DialogFrame(
      title: t('Editar professor', 'Edit teacher', 'Editar profesor'),
      busy: _busy,
      actionLabel: t('Salvar', 'Save', 'Guardar'),
      onSubmit: _save,
      children: [
        _FormSection(t('Identificação', 'Identification', 'Identificación'), [
          _Input(
            label: t(
              'Nome exibido nas indicações',
              'Name shown in referrals',
              'Nombre mostrado en referidos',
            ),
            controller: _name,
          ),
        ]),
        _FormSection(
          t(
            'Parceria e indicação',
            'Partnership and referral',
            'Alianza y referidos',
          ),
          [
            _Input(
              label: t('Comissão %', 'Commission %', 'Comisión %'),
              controller: _bps,
              error: _bpsErr,
              keyboard: TextInputType.number,
            ),
            _Input(
              label: t(
                'Código de indicação',
                'Referral code',
                'Código de referencia',
              ),
              controller: _code,
            ),
          ],
        ),
        _FormSection(
          t('Dados financeiros', 'Financial details', 'Datos financieros'),
          [..._payoutFields(t, _payout, () => setState(() {}), error: _pixErr)],
        ),
      ],
    );
  }
}
