import 'package:shared_preferences/shared_preferences.dart';
import '../models/keyboard_key.dart';

class KeyboardService {
  KeyboardService._();

  static const _globalKey = 'keyboard_global';
  static String _hostKey(String hostId) => 'keyboard_host_$hostId';

  static Future<KeyboardLayout> getGlobalLayout() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_globalKey);
    if (json == null) return KeyboardLayout.defaultLayout();
    return KeyboardLayout.fromJsonString(json);
  }

  static Future<void> saveGlobalLayout(KeyboardLayout layout) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_globalKey, layout.toJsonString());
  }

  static Future<KeyboardLayout?> getHostLayout(String hostId) async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_hostKey(hostId));
    if (json == null) return null;
    return KeyboardLayout.fromJsonString(json);
  }

  static Future<void> saveHostLayout(
      String hostId, KeyboardLayout layout) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_hostKey(hostId), layout.toJsonString());
  }

  static Future<void> clearHostLayout(String hostId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_hostKey(hostId));
  }

  /// Returns host-specific layout if set, otherwise global layout.
  static Future<KeyboardLayout> getEffectiveLayout(String? hostId) async {
    if (hostId != null) {
      final hostLayout = await getHostLayout(hostId);
      if (hostLayout != null) return hostLayout;
    }
    return getGlobalLayout();
  }
}
