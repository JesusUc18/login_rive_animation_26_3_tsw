import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// Dirección del backend de Spring Boot, editable desde Ajustes y guardada
// en el teléfono. Así el mismo APK funciona:
// - con cable USB:  http://localhost:8090 (requiere `adb reverse tcp:8090 tcp:8090`)
// - sin cable:      http://<IP de Tailscale de la laptop>:8090
class ServerConfig {
  static const String defaultUrl = 'http://localhost:8090';
  static const int defaultPort = 8090;
  static const _prefsKey = 'server_url';

  // Dirección actual; ProductApi y SalesApi la leen en cada petición
  static final ValueNotifier<String> url = ValueNotifier(defaultUrl);

  // Se llama una vez en main() antes de runApp
  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved != null && saved.isNotEmpty) url.value = saved;
    } catch (_) {
      // Si no se puede leer, se queda la dirección por defecto
    }
  }

  static Future<void> save(String value) async {
    final normalized = normalize(value);
    url.value = normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, normalized);
  }

  // Acepta "100.64.1.2", "100.64.1.2:8090" o "http://100.64.1.2:8090/"
  // y regresa siempre "http(s)://host:puerto" sin diagonal final.
  static String normalize(String input) {
    var text = input.trim();
    if (text.isEmpty) return defaultUrl;
    if (!text.contains('://')) text = 'http://$text';
    final uri = Uri.tryParse(text);
    if (uri == null || uri.host.isEmpty) return text;
    final port = uri.hasPort
        ? uri.port
        : (uri.scheme == 'https' ? null : defaultPort);
    return Uri(scheme: uri.scheme, host: uri.host, port: port).toString();
  }

  static bool isValid(String input) {
    final uri = Uri.tryParse(normalize(input));
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  // Prueba la conexión pidiendo /products; true si el backend responde
  static Future<bool> test(String input) async {
    try {
      final res = await http
          .get(Uri.parse('${normalize(input)}/products'))
          .timeout(const Duration(seconds: 5));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
