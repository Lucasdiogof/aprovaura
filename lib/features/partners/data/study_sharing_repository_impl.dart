import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/features/partners/domain/study_sharing.dart';

class StudySharingRepositoryImpl implements StudySharingRepository {
  StudySharingRepositoryImpl(this._db);
  final SupabaseClient _db;

  @override
  Future<Map<String, dynamic>?> load() async {
    try {
      final r = await _db.rpc<dynamic>('get_my_sharing_authorization');
      return r is Map ? Map<String, dynamic>.from(r) : null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> _ok(Future<dynamic> Function() op) async {
    try {
      await op();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> setSharing(bool on) =>
      _ok(() => _db.rpc<dynamic>('set_study_sharing', params: {'p_granted': on, 'p_version': 'app-v1'}));

  @override
  Future<bool> authorizeAdult() =>
      _ok(() => _db.rpc<dynamic>('authorize_adult_sharing', params: {'p_version': 'app-v1'}));
}
