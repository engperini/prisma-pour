import 'package:shared_preferences/shared_preferences.dart';

import 'platform_store_native.dart'
    if (dart.library.js_interop) 'platform_store_web.dart'
    as platform;

class LocalStore {
  LocalStore._(this.values, this._write);
  final Map<String, String> values;
  final Future<void> Function(String, String) _write;

  static Future<LocalStore> open() async {
    if (platform.isBrowser) {
      return LocalStore._(platform.readAll(), platform.write);
    }
    final prefs = await SharedPreferences.getInstance();
    final values = <String, String>{};
    for (final key in prefs.getKeys()) {
      final value = prefs.getString(key);
      if (value != null) values[key] = value;
    }
    return LocalStore._(values, (key, value) async {
      await prefs.setString(key, value);
    });
  }

  Future<void> write(String key, String value) async {
    values[key] = value;
    await _write(key, value);
  }
}
