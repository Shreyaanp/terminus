import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static SharedPreferences? _prefs;

  static Future<SharedPreferences> get prefs async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  static Future<double> getFontSize() async =>
      (await prefs).getDouble('fontSize') ?? 14.0;

  static Future<void> setFontSize(double v) async =>
      (await prefs).setDouble('fontSize', v);

  static Future<String> getTheme() async =>
      (await prefs).getString('theme') ?? 'dark';

  static Future<void> setTheme(String v) async =>
      (await prefs).setString('theme', v);

  static Future<int> getDefaultPort() async =>
      (await prefs).getInt('defaultPort') ?? 22;

  static Future<void> setDefaultPort(int v) async =>
      (await prefs).setInt('defaultPort', v);
}
