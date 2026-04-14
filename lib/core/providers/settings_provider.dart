import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final pushNotifProvider = StateProvider<bool>((ref) => true);
final localNotifProvider = StateProvider<bool>((ref) => true);
final darkModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

class SettingsService {
  static late SharedPreferences _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static bool getBool(String key, {bool defaultValue = true}) {
    return _prefs.getBool(key) ?? defaultValue;
  }

  static String getString(String key, {String defaultValue = 'system'}) {
    return _prefs.getString(key) ?? defaultValue;
  }

  static Future<void> setBool(String key, bool val) async {
    await _prefs.setBool(key, val);
  }

  static Future<void> setString(String key, String val) async {
    await _prefs.setString(key, val);
  }
}
