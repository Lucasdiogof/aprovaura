import 'package:supabase_flutter/supabase_flutter.dart';

/// Falha de uma operação do portal. [code] é o SQLSTATE do servidor quando existe
/// (42501 = sem permissão, P00xx = regra de negócio).
class PortalException implements Exception {
  PortalException(this.code, this.message);
  final String? code;
  final String message;
  bool get forbidden => code == '42501';
  @override
  String toString() => message;
}

enum PasswordFailure { wrongCurrent, weak, same, rateLimited, network, unknown }

class PasswordChangeException implements Exception {
  PasswordChangeException(this.kind);
  final PasswordFailure kind;
  @override
  String toString() => 'PasswordChangeException($kind)';
}

PasswordFailure classifyPasswordError(AuthException e) {
  if (e is AuthRetryableFetchException) return PasswordFailure.network;
  return switch (e.code) {
    'invalid_credentials' => PasswordFailure.wrongCurrent,
    'weak_password' => PasswordFailure.weak,
    'same_password' => PasswordFailure.same,
    'over_request_rate_limit' ||
    'over_email_send_rate_limit' => PasswordFailure.rateLimited,
    _ =>
      e.statusCode == '429'
          ? PasswordFailure.rateLimited
          : PasswordFailure.unknown,
  };
}

/// Único ponto de contato do portal com o servidor. Só chama RPCs `admin_*`
/// (cada uma valida o administrador no banco) e a Edge Function de
/// provisionamento. Nenhuma chave privilegiada existe no cliente.
class PortalApi {
  PortalApi(this._client, {this.onForbidden, this.onSessionLost});

  final SupabaseClient _client;
  final void Function()? onForbidden;
  final void Function()? onSessionLost;

  Future<T> _rpc<T>(String fn, [Map<String, dynamic>? params]) async {
    try {
      final r = await _client.rpc<dynamic>(fn, params: params);
      return r as T;
    } on PostgrestException catch (e) {
      if (e.code == '42501') onForbidden?.call();
      if (e.code == 'PGRST301' || e.message.contains('JWT'))
        onSessionLost?.call();
      throw PortalException(e.code, e.message);
    } on AuthException catch (e) {
      // Sem rede para renovar o token não é sessão perdida: só avisa e deixa tentar de novo.
      if (e is! AuthRetryableFetchException) onSessionLost?.call();
      throw PortalException('auth', e.message);
    }
  }

  Future<Map<String, dynamic>> _map(
    String fn, [
    Map<String, dynamic>? p,
  ]) async =>
      Map<String, dynamic>.from(await _rpc<Map<dynamic, dynamic>>(fn, p));

  static String _d(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Papéis lidos direto do servidor (nunca da autorização offline).
  Future<Map<String, dynamic>> me() => _map('get_my_access');

  /// Nome de exibição do PRÓPRIO usuário (a RPC grava só `profiles.name` de auth.uid()).
  Future<String> updateMyName(String name) =>
      _rpc<String>('update_my_profile_name', {'p_name': name});

  /// Troca a senha do usuário logado. Reautentica com a senha atual (signInWithPassword na sessão do portal) e então
  /// updateUser(password): a sessão recém-criada satisfaz o "secure password change" do projeto sem código por e-mail.
  /// O GoTrue encerra as OUTRAS sessões da conta ao trocar a senha; esta, a nova, é a que continua válida. A senha
  /// nunca é guardada nem registrada.
  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    final email = _client.auth.currentUser?.email;
    if (email == null) throw PasswordChangeException(PasswordFailure.unknown);
    try {
      await _client.auth.signInWithPassword(email: email, password: current);
      await _client.auth.updateUser(UserAttributes(password: next));
    } on AuthException catch (e) {
      throw PasswordChangeException(classifyPasswordError(e));
    } catch (_) {
      throw PasswordChangeException(PasswordFailure.network);
    }
  }

  Future<int> pendingRequests() async =>
      (await _rpc<num>('admin_pending_change_count')).toInt();

  Future<Map<String, dynamic>> dashboard(DateTime from, DateTime to) =>
      _map('admin_dashboard', {'p_from': _d(from), 'p_to': _d(to)});

  Future<Map<String, dynamic>> users({
    String? search,
    String? access,
    String? partner,
    String? referral,
    String? email,
    DateTime? from,
    DateTime? to,
    String sort = 'created',
    String dir = 'desc',
    int limit = 25,
    int offset = 0,
  }) => _map('admin_list_users', {
    'p_search': search,
    'p_access': access,
    'p_partner': partner,
    'p_referral': referral,
    'p_email': email,
    'p_from': from == null ? null : _d(from),
    'p_to': to == null ? null : _d(to),
    'p_sort': sort,
    'p_dir': dir,
    'p_limit': limit,
    'p_offset': offset,
  });

  Future<Map<String, dynamic>> user(String id) =>
      _map('admin_get_user', {'p_user': id});

  Future<void> grantPremium(
    String user, {
    int? days,
    DateTime? endsAt,
    bool indefinite = false,
    String? note,
  }) => _rpc<dynamic>('admin_grant_premium', {
    'p_user': user,
    'p_days': days,
    'p_ends_at': endsAt?.toUtc().toIso8601String(),
    'p_indefinite': indefinite,
    'p_note': note,
  });

  Future<void> revokeEntitlement(String id, {String? note}) =>
      _rpc<dynamic>('admin_revoke_entitlement', {'p_id': id, 'p_note': note});

  Future<void> setStudentPartner(
    String student,
    String? partner, {
    String? note,
  }) => _rpc<dynamic>('admin_set_student_partner', {
    'p_student': student,
    'p_partner': partner,
    'p_note': note,
  });

  Future<Map<String, dynamic>> partners({
    String? search,
    String? status,
    int limit = 25,
    int offset = 0,
  }) => _map('admin_list_partners', {
    'p_search': search,
    'p_status': status,
    'p_limit': limit,
    'p_offset': offset,
  });

  Future<Map<String, dynamic>> partner(String id) =>
      _map('admin_get_partner', {'p_partner': id});

  Future<void> updatePartner(String id, Map<String, dynamic> patch) =>
      _rpc<dynamic>('admin_update_partner', {
        'p_partner': id,
        'p_patch': patch,
      });

  /// Dados de recebimento (Pix ou conta). `full` devolve tudo e fica registrado na auditoria.
  Future<Map<String, dynamic>> partnerPayout(String id, {bool full = false}) =>
      _map('admin_get_partner_payout', {'p_partner': id, 'p_full': full});

  /// Cria (ou reutiliza) a conta pelo e-mail e cria a parceria. Edge Function.
  Future<Map<String, dynamic>> provisionPartner({
    required String email,
    required String name,
    required String username,
    required String lang,
    String? code,
    int? bps,
    Map<String, dynamic>? payout,
  }) async {
    try {
      final r = await _client.functions.invoke(
        'admin-provision-partner',
        body: {
          'email': email,
          'display_name': name,
          'username': username,
          'lang': lang,
          'referral_code': code,
          'commission_bps': bps,
          'payout': payout,
        },
      );
      return Map<String, dynamic>.from(r.data as Map);
    } on FunctionException catch (e) {
      final d = e.details;
      final err = d is Map ? '${d['error']}' : 'unavailable';
      if (e.status == 403) onForbidden?.call();
      throw PortalException(err, err);
    }
  }

  Future<Map<String, dynamic>> changeRequests({
    String? status,
    int limit = 25,
    int offset = 0,
  }) => _map('admin_list_change_requests', {
    'p_status': status,
    'p_limit': limit,
    'p_offset': offset,
  });

  Future<Map<String, dynamic>> reviewRequest(
    String id,
    bool approve, {
    String? note,
  }) => _map('admin_review_partner_change', {
    'p_request': id,
    'p_approve': approve,
    'p_note': note,
  });

  Future<Map<String, dynamic>> subscriptions({
    String? source,
    String? state,
    String? search,
    int limit = 25,
    int offset = 0,
  }) => _map('admin_list_subscriptions', {
    'p_source': source,
    'p_state': state,
    'p_search': search,
    'p_limit': limit,
    'p_offset': offset,
  });

  Future<Map<String, dynamic>> config() => _map('admin_get_config');

  Future<void> updateConfig(Map<String, dynamic> patch) =>
      _rpc<dynamic>('admin_update_commercial_config', {'p_patch': patch});

  Future<Map<String, dynamic>> audit({
    String? actor,
    String? action,
    String? target,
    DateTime? from,
    DateTime? to,
    int limit = 25,
    int offset = 0,
  }) => _map('admin_list_audit', {
    'p_actor': actor,
    'p_action': action,
    'p_target': target,
    'p_from': from == null ? null : _d(from),
    'p_to': to == null ? null : _d(to),
    'p_limit': limit,
    'p_offset': offset,
  });

  Future<List<String>> auditActions() async => (await _rpc<List<dynamic>>(
    'admin_audit_actions',
  )).map((e) => '$e').toList();

  /// Mensuração agregada de campanhas pagas (sem dado de pessoa). Só administrador (valida no banco).
  Future<Map<String, dynamic>> campaignReport() =>
      _map('admin_campaign_report');

  Future<void> saveCampaignMetrics({
    required String campaign,
    required String creative,
    required DateTime day,
    required double spend,
    required int impressions,
    required int clicks,
  }) => _rpc<dynamic>('admin_save_campaign_metrics', {
    'p_campaign': campaign,
    'p_creative': creative,
    'p_day': _d(day),
    'p_spend': spend,
    'p_impressions': impressions,
    'p_clicks': clicks,
  });

  Future<Map<String, dynamic>> auditNeighbors(int id) =>
      _map('admin_audit_neighbors', {'p_id': id});

  // ----- Portal do professor (identificado SEMPRE pela sessão no servidor) -----
  Future<Map<String, dynamic>> partnerMe() => _map('partner_portal_me');

  Future<Map<String, dynamic>> partnerDashboard(DateTime from, DateTime to) =>
      _map('partner_dashboard', {'p_from': _d(from), 'p_to': _d(to)});

  Future<Map<String, dynamic>> partnerUsage(DateTime from, DateTime to) =>
      _map('partner_usage', {'p_from': _d(from), 'p_to': _d(to)});

  Future<Map<String, dynamic>> partnerStudents({
    String? search,
    String? filter,
    String sort = 'linked',
    String dir = 'desc',
    int limit = 25,
    int offset = 0,
  }) => _map('partner_list_students', {
    'p_search': search,
    'p_filter': filter,
    'p_sort': sort,
    'p_dir': dir,
    'p_limit': limit,
    'p_offset': offset,
  });

  Future<Map<String, dynamic>> partnerStudent(String id) =>
      _map('partner_student_detail', {'p_student': id});

  Future<Map<String, dynamic>> partnerFinance({
    int limit = 25,
    int offset = 0,
  }) => _map('partner_finance', {'p_limit': limit, 'p_offset': offset});

  // ----- Correção de redação por IA (provedores gratuitos, fallback) -----
  Future<Map<String, dynamic>> essayAiOverview() =>
      _map('admin_essay_ai_overview');

  Future<void> essayAiSet(
    String provider,
    Map<String, dynamic> patch, {
    String? note,
  }) => _rpc<dynamic>('admin_essay_ai_set', {
    'p_provider': provider,
    'p_patch': patch,
    'p_note': note,
  });

  Future<void> essayAiSetOrder(List<String> order, {String? note}) =>
      _rpc<dynamic>('admin_essay_ai_set_order', {
        'p_order': order,
        'p_note': note,
      });

  // ----- Denúncias de correção por IA (contrato com o backend 1.3.1) -----
  /// `admin_list_flashcard_reviews`: paginado por chave ([after] = último id). [state]: attention | cards | translations |
  /// stale | published | all.
  Future<List<Map<String, dynamic>>> flashcardReviews({
    String state = 'attention',
    String? subject,
    String? locale,
    String? after,
    int limit = 20,
  }) async {
    final r = await _rpc<List<dynamic>>('admin_list_flashcard_reviews', {
      'p_after': after,
      'p_limit': limit,
      'p_state': state,
      'p_subject': subject,
      'p_locale': locale,
    });
    return [for (final e in r) Map<String, dynamic>.from(e as Map)];
  }

  Future<Map<String, dynamic>> flashcardHistory(String id) async =>
      Map<String, dynamic>.from(
        await _rpc<Map<dynamic, dynamic>>('admin_get_flashcard_history', {
          'p_id': id,
        }),
      );

  /// Aprova (publish=true) ou retira (false) EXATAMENTE esta versão; conflito de versão = PT409.
  Future<void> reviewFlashcard(String id, int version, bool publish) =>
      _rpc<dynamic>('admin_review_flashcard', {
        'p_id': id,
        'p_version': version,
        'p_publish': publish,
      });

  Future<void> reviewFlashcardTranslation(
    String id,
    String locale,
    int sourceVersion,
    int revision,
    bool approve,
  ) => _rpc<dynamic>('admin_review_flashcard_translation', {
    'p_id': id,
    'p_locale': locale,
    'p_source_version': sourceVersion,
    'p_revision': revision,
    'p_approve': approve,
  });

  /// `admin_list_essay_correction_reports(p_status, p_limit)`: sem o texto da redação (só motivo/detalhe do aluno,
  /// provedor, modelo e nota). [status] null = todas.
  Future<List<Map<String, dynamic>>> essayCorrectionReports({
    String? status = 'open',
    int limit = 50,
  }) async {
    final r = await _rpc<List<dynamic>>('admin_list_essay_correction_reports', {
      'p_status': status,
      'p_limit': limit,
    });
    return [for (final e in r) Map<String, dynamic>.from(e as Map)];
  }

  /// `admin_resolve_essay_correction_report(p_id, p_status, p_note)`; status: open | reviewing | resolved | dismissed.
  Future<void> resolveEssayCorrectionReport(
    String id,
    String status, {
    String? note,
  }) => _rpc<dynamic>('admin_resolve_essay_correction_report', {
    'p_id': id,
    'p_status': status,
    'p_note': note,
  });

  // ----- Integrações de pagamento (Etapa 07) -----
  Future<Map<String, dynamic>> paymentsStatus() =>
      _map('admin_payments_status');

  Future<Map<String, dynamic>> paymentEvents({
    String? status,
    String? provider,
    int limit = 25,
    int offset = 0,
  }) => _map('admin_list_payment_events', {
    'p_status': status,
    'p_provider': provider,
    'p_limit': limit,
    'p_offset': offset,
  });

  Future<void> requeuePaymentEvent(int id) =>
      _rpc<dynamic>('admin_requeue_event', {'p_id': id});

  // ----- Financeiro (Etapa 06) -----
  Future<Map<String, dynamic>> financeDashboard(DateTime from, DateTime to) =>
      _map('admin_finance_dashboard', {'p_from': _d(from), 'p_to': _d(to)});

  Future<Map<String, dynamic>> payments({
    String? search,
    String? provider,
    String? status,
    String? plan,
    String? partner,
    String? recon,
    DateTime? from,
    DateTime? to,
    String sort = 'paid_at',
    String dir = 'desc',
    int limit = 25,
    int offset = 0,
  }) => _map('admin_list_payments', {
    'p_search': search,
    'p_provider': provider,
    'p_status': status,
    'p_plan': plan,
    'p_partner': partner,
    'p_recon': recon,
    'p_from': from == null ? null : _d(from),
    'p_to': to == null ? null : _d(to),
    'p_sort': sort,
    'p_dir': dir,
    'p_limit': limit,
    'p_offset': offset,
  });

  Future<Map<String, dynamic>> payment(String id) =>
      _map('admin_get_payment', {'p_id': id});

  Future<void> reconcilePaymentTax(
    String provider,
    String externalId,
    int cents,
  ) => _rpc<dynamic>('admin_reconcile_payment_tax', {
    'p_provider': provider,
    'p_external_id': externalId,
    'p_tax_cents': cents,
  });

  Future<Map<String, dynamic>> closing(
    DateTime competence, {
    String? search,
    int limit = 50,
    int offset = 0,
  }) => _map('admin_partner_closing', {
    'p_competence': _d(competence),
    'p_search': search,
    'p_limit': limit,
    'p_offset': offset,
  });

  Future<Map<String, dynamic>> partnerCommissions(
    String id, {
    int limit = 25,
    int offset = 0,
  }) => _map('admin_partner_commissions', {
    'p_partner': id,
    'p_limit': limit,
    'p_offset': offset,
  });

  Future<Map<String, dynamic>> payouts({
    String? partner,
    String? status,
    int limit = 25,
    int offset = 0,
  }) => _map('admin_list_payouts', {
    'p_partner': partner,
    'p_status': status,
    'p_limit': limit,
    'p_offset': offset,
  });

  Future<void> registerPayout({
    required String partner,
    required int cents,
    required DateTime competence,
    required DateTime paidAt,
    String? note,
    String? reference,
    required String key,
  }) => _rpc<dynamic>('admin_register_payout', {
    'p_partner': partner,
    'p_amount_cents': cents,
    'p_competence': _d(competence),
    'p_paid_at': paidAt.toUtc().toIso8601String(),
    'p_note': note,
    'p_reference': reference,
    'p_idempotency_key': key,
  });

  Future<void> reversePayout(String id, String reason) => _rpc<dynamic>(
    'admin_reverse_payout',
    {'p_payout': id, 'p_reason': reason},
  );

  Future<Map<String, dynamic>> partnerPix(String id) =>
      _map('admin_get_partner_pix', {'p_partner': id});

  Future<Map<String, dynamic>> importReport({
    required String provider,
    required String kind,
    required DateTime competence,
    String? fileName,
    required String sha256,
    required List<Map<String, dynamic>> lines,
  }) => _map('admin_import_report', {
    'p_provider': provider,
    'p_kind': kind,
    'p_competence': _d(competence),
    'p_file_name': fileName,
    'p_sha256': sha256,
    'p_lines': lines,
  });

  Future<Map<String, dynamic>> applyReport(String id) =>
      _map('admin_apply_report', {'p_import': id});

  Future<List<Map<String, dynamic>>> reportImports() async => [
    for (final e in (await _rpc<List<dynamic>>('admin_list_report_imports')))
      Map<String, dynamic>.from(e as Map<dynamic, dynamic>),
  ];

  Future<Map<String, dynamic>> reportImport(String id) =>
      _map('admin_get_report_import', {'p_import': id});

  Future<Map<String, dynamic>> expenses({
    DateTime? from,
    DateTime? to,
    String? category,
    int limit = 25,
    int offset = 0,
  }) => _map('admin_list_expenses', {
    'p_from': from == null ? null : _d(from),
    'p_to': to == null ? null : _d(to),
    'p_category': category,
    'p_limit': limit,
    'p_offset': offset,
  });

  Future<void> saveExpense({
    String? id,
    required String description,
    required String category,
    required int cents,
    required DateTime date,
    String? note,
  }) => id == null
      ? _rpc<dynamic>('admin_create_expense', {
          'p_description': description,
          'p_category': category,
          'p_amount_cents': cents,
          'p_date': _d(date),
          'p_note': note,
        })
      : _rpc<dynamic>('admin_update_expense', {
          'p_id': id,
          'p_description': description,
          'p_category': category,
          'p_amount_cents': cents,
          'p_date': _d(date),
          'p_note': note,
        });

  Future<void> voidExpense(String id, String reason) =>
      _rpc<dynamic>('admin_void_expense', {'p_id': id, 'p_reason': reason});

  Future<void> addExpenseCategory(String name) =>
      _rpc<dynamic>('admin_add_expense_category', {'p_name': name});

  Future<String> financeExport(
    String kind, {
    DateTime? from,
    DateTime? to,
    String? partner,
    String? provider,
  }) async =>
      '${await _rpc<dynamic>('admin_finance_export', {'p_kind': kind, 'p_from': from == null ? null : _d(from), 'p_to': to == null ? null : _d(to), 'p_partner': partner, 'p_provider': provider})}';

  Future<String> partnerExport(
    String kind, {
    DateTime? from,
    DateTime? to,
  }) async =>
      '${await _rpc<dynamic>('partner_finance_export', {'p_kind': kind, 'p_from': from == null ? null : _d(from), 'p_to': to == null ? null : _d(to)})}';
}
