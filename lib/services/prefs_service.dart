import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// Small values kept on this device with SharedPreferences.
///
/// Firestore stays the source of truth for user data. This is only for
/// things that belong to the device, such as the last email used to log in.
class PrefsService {
  PrefsService._(this._prefs);
  final SharedPreferences _prefs;

  /// Loads SharedPreferences once at startup, so every read after this is
  /// synchronous.
  static Future<PrefsService> load() async =>
      PrefsService._(await SharedPreferences.getInstance());

  static const _lastEmailKey = 'last_email';

  /// The email of the last user who logged in on this device, if any.
  String? get lastEmail => _prefs.getString(_lastEmailKey);

  Future<void> saveLastEmail(String email) {
    final e = email.trim();
    if (e.isEmpty) return Future.value();
    return _prefs.setString(_lastEmailKey, e);
  }

  String _settingsKey(String uid) => 'settings_$uid';

  AppSettings? settingsOf(String uid) {
    final raw = _prefs.getString(_settingsKey(uid));
    if (raw == null) return null;
    try {
      return AppSettings.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSettings(String uid, AppSettings s) =>
      _prefs.setString(_settingsKey(uid), jsonEncode(s.toMap()));

  static const _lastTabKey = 'last_tab';

  int get lastTab => _prefs.getInt(_lastTabKey) ?? 0;

  Future<void> saveLastTab(int i) => _prefs.setInt(_lastTabKey, i);
}
