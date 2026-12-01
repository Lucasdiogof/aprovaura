import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/network/request_guard.dart';
import 'package:aura/features/age/domain/age_repository.dart';
import 'package:aura/features/age/domain/age_status.dart';

const _guardianFn = 'guardian-authorization';

String _isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String? _errorCode(Object? details) =>
    details is Map && details['error'] is String
    ? details['error'] as String
    : null;

class AgeRepositoryImpl implements AgeRepository {
  AgeRepositoryImpl(this._client);
  final SupabaseClient _client;

  @override
  Future<AgeError?> setBirthDate(DateTime date) async {
    try {
      await _client
          .rpc<dynamic>('set_my_birth_date', params: {'p_date': _isoDate(date)})
          .withRequestTimeout();
      return null;
    } on PostgrestException catch (e) {
      return switch (e.code) {
        'P0053' => AgeError.invalidDate,
        'P0054' => AgeError.needsSupport,
        _ => _fromFailure(failureFromError(e)),
      };
    } catch (e) {
      return _fromFailure(failureFromError(e));
    }
  }

  @override
  Future<AgeError?> requestGuardian({
    required String email,
    required bool wantShare,
    required String lang,
  }) async {
    try {
      await _client.functions
          .invoke(
            _guardianFn,
            body: {
              'action': 'request',
              'guardian_email': email.trim(),
              'want_share': wantShare,
              'lang': lang,
            },
          )
          .withRequestTimeout();
      return null;
    } on FunctionException catch (e) {
      return switch (_errorCode(e.details)) {
        'invalid_email' => AgeError.invalidEmail,
        'same_email' => AgeError.sameEmail,
        'too_many' => AgeError.tooMany,
        'not_applicable' => AgeError.notApplicable,
        'mail_unavailable' => AgeError.mailUnavailable,
        _ => AgeError.generic,
      };
    } catch (e) {
      return _fromFailure(failureFromError(e));
    }
  }

  AgeError _fromFailure(Failure f) =>
      isConnectionFailure(f) ? AgeError.network : AgeError.generic;
}

/// Página do responsável: mesma Edge Function, sem depender de sessão (o token do e-mail é a credencial).
class GuardianPortalApiImpl implements GuardianPortalApi {
  GuardianPortalApiImpl(this._client);
  final SupabaseClient _client;

  Future<GuardianReply> _call(Map<String, dynamic> body) async {
    try {
      final res = await _client.functions
          .invoke(_guardianFn, body: body)
          .withRequestTimeout();
      final data = res.data;
      if (data is Map && data['state'] is String) {
        return GuardianReply(
          view: GuardianView.fromJson(Map<String, dynamic>.from(data)),
        );
      }
      return const GuardianReply();
    } on FunctionException catch (e) {
      return GuardianReply(error: _errorCode(e.details) ?? 'generic');
    } catch (_) {
      return const GuardianReply(error: 'network');
    }
  }

  @override
  Future<GuardianReply> status(String token) =>
      _call({'action': 'status', 'token': token});

  /// decide/set_scope: depois de gravar, relê o estado (não depende do formato da resposta).
  Future<GuardianReply> _then(GuardianReply r, String token) async =>
      r.ok ? status(token) : r;

  @override
  Future<GuardianReply> decide(
    String token, {
    required bool use,
    required bool share,
    bool ai = false,
  }) async => _then(
    await _call({
      'action': 'decide',
      'token': token,
      'use': use,
      'share': share,
      'ai': ai,
      'declared': true,
    }),
    token,
  );

  @override
  Future<GuardianReply> setScope(
    String token, {
    required String scope,
    required bool granted,
  }) async => _then(
    await _call({
      'action': 'set_scope',
      'token': token,
      'scope': scope,
      'granted': granted,
    }),
    token,
  );

  @override
  Future<GuardianReply> delete(String token) =>
      _call({'action': 'delete', 'token': token});
}
