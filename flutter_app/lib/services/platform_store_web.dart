import 'package:web/web.dart' as web;

const isBrowser = true;
Map<String, String> readAll() {
  final storage = web.window.localStorage;
  final values = <String, String>{};
  for (var index = 0; index < storage.length; index++) {
    final key = storage.key(index);
    if (key != null) {
      final value = storage.getItem(key);
      if (value != null) values[key] = value;
    }
  }
  return values;
}

Future<void> write(String key, String value) async {
  web.window.localStorage.setItem(key, value);
}
