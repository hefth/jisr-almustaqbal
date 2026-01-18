import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SimpleCache {
  static const _tsSuffix = ':ts';

  Future<T?> getJson<T>(
    String key, {
    required T Function(Object? json) parse,
    required Duration maxAge,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    final ts = prefs.getInt('$key$_tsSuffix');
    if (raw == null || ts == null) return null;
    final age = DateTime.now().millisecondsSinceEpoch - ts;
    if (age > maxAge.inMilliseconds) return null;
    final decoded = jsonDecode(raw);
    return parse(decoded);
  }

  Future<void> setJson(String key, Object value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(value));
    await prefs.setInt('$key$_tsSuffix', DateTime.now().millisecondsSinceEpoch);
  }

  Future<void> clear(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
    await prefs.remove('$key$_tsSuffix');
  }
}
