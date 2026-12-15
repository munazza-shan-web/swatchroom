import 'package:web/web.dart' as web;

const key = 'swatchroom.v1';
Future<String?> read() async => web.window.localStorage.getItem(key);
Future<void> write(String raw) async =>
    web.window.localStorage.setItem(key, raw);
