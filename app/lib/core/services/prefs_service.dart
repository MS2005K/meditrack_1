import 'package:shared_preferences/shared_preferences.dart';

/// Thin wrapper over SharedPreferences for NON-sensitive local settings
/// (remembered email, text size, notification toggles, recent searches).
/// Passwords and tokens are never stored here.
class PrefsService {
  PrefsService._(this._prefs);

  final SharedPreferences _prefs;

  static Future<PrefsService> init() async =>
      PrefsService._(await SharedPreferences.getInstance());

  static const _rememberedEmail = 'remembered_email';
  static const _textScale = 'text_scale';
  static const _recentSearches = 'recent_searches';

  String? get rememberedEmail => _prefs.getString(_rememberedEmail);

  Future<void> setRememberedEmail(String? email) => email == null
      ? _prefs.remove(_rememberedEmail)
      : _prefs.setString(_rememberedEmail, email);

  double get textScale => _prefs.getDouble(_textScale) ?? 1.0;
  Future<void> setTextScale(double value) => _prefs.setDouble(_textScale, value);

  /// Always a growable copy (callers wrap it in an RxList and mutate it).
  List<String> get recentSearches =>
      List.of(_prefs.getStringList(_recentSearches) ?? const <String>[]);
  Future<void> setRecentSearches(List<String> values) =>
      _prefs.setStringList(_recentSearches, values);

  bool flag(String key, {bool fallback = true}) =>
      _prefs.getBool('flag_$key') ?? fallback;
  Future<void> setFlag(String key, bool value) =>
      _prefs.setBool('flag_$key', value);
}
