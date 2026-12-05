import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/features/content_category/domain/content_category.dart';

/// The objective the person is studying for. Persisted per user (key holds
/// the user id) and read by the repositories on every request, so switching
/// tabs changes subjects, topics, questions and quick practice together.
class ContentCategoryCubit extends Cubit<ContentCategory> {
  ContentCategoryCubit(this._prefs, this._userId)
    : super(_read(_prefs, _userId()));

  final SharedPreferences _prefs;
  final String? Function() _userId;

  static String _key(String? userId) => 'content_category.${userId ?? 'anon'}';

  static ContentCategory _read(SharedPreferences prefs, String? userId) =>
      ContentCategory.fromDb(prefs.getString(_key(userId))) ??
      ContentCategory.enem;

  /// Re-reads the saved choice (the signed-in user may have changed).
  void reload() => emit(_read(_prefs, _userId()));

  static String _areaKey(String? userId, ContentCategory c) =>
      'practice_area.${userId ?? 'anon'}.${c.dbValue}';

  /// Filtro de área salvo da tela Praticar para [category] (null = todas).
  String? savedArea(ContentCategory category) =>
      _prefs.getString(_areaKey(_userId(), category));

  Future<void> saveArea(ContentCategory category, String? area) async {
    try {
      final key = _areaKey(_userId(), category);
      if (area == null) {
        await _prefs.remove(key);
      } else {
        await _prefs.setString(key, area);
      }
    } catch (_) {}
  }

  Future<void> select(ContentCategory category) async {
    if (category == state) return;
    emit(category);
    try {
      await _prefs.setString(_key(_userId()), category.dbValue);
    } catch (_) {}
  }
}
