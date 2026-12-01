import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:login_rive_animation_26_3_tsw/supabase_config.dart';

// Error al subir una imagen, con un mensaje listo para mostrarse
class StorageException implements Exception {
  const StorageException(this.message);
  final String message;

  @override
  String toString() => message;
}

// Sube imágenes al bucket público de Supabase Storage usando su API REST
// y regresa la URL pública que se guarda en el producto (imageUrl).
class StorageApi {
  static const _timeout = Duration(seconds: 30);

  static bool get isConfigured =>
      SupabaseConfig.anonKey.isNotEmpty &&
      !SupabaseConfig.anonKey.startsWith('PEGA-AQUI');

  // URL pública de un archivo del bucket
  static String publicUrl(String path) =>
      '${SupabaseConfig.url}/storage/v1/object/public/${SupabaseConfig.bucket}/$path';

  static Map<String, String> _headers(String contentType) {
    final key = SupabaseConfig.anonKey;
    return {
      'apikey': key,
      // Las llaves anon "legacy" son JWT y también van como Bearer;
      // las nuevas (sb_publishable_...) solo van en `apikey`.
      if (key.startsWith('eyJ')) 'Authorization': 'Bearer $key',
      'Content-Type': contentType,
      'x-upsert': 'false',
    };
  }

  static String _contentType(String extension) => switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    _ => 'image/jpeg',
  };

  // Sube los bytes de una imagen y regresa su URL pública.
  // [fileName] solo se usa para conocer la extensión.
  static Future<String> uploadProductImage(
    Uint8List bytes,
    String fileName,
  ) async {
    if (!isConfigured) {
      throw const StorageException(
        'Falta configurar la llave de Supabase en lib/supabase_config.dart.',
      );
    }

    final dot = fileName.lastIndexOf('.');
    var ext = dot == -1 ? 'jpg' : fileName.substring(dot + 1).toLowerCase();
    if (ext == 'jpeg') ext = 'jpg';
    if (!const {'jpg', 'png', 'webp', 'gif'}.contains(ext)) ext = 'jpg';

    // Nombre único para no sobrescribir imágenes existentes
    final path = 'app/producto_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final uri = Uri.parse(
      '${SupabaseConfig.url}/storage/v1/object/${SupabaseConfig.bucket}/$path',
    );

    final http.Response res;
    try {
      res = await http
          .post(uri, headers: _headers(_contentType(ext)), body: bytes)
          .timeout(_timeout);
    } catch (_) {
      throw const StorageException(
        'No se pudo conectar con Supabase. Revisa el internet del teléfono.',
      );
    }

    if (res.statusCode == 200 || res.statusCode == 201) return publicUrl(path);

    if (res.statusCode == 400 ||
        res.statusCode == 401 ||
        res.statusCode == 403) {
      // Supabase responde así cuando falta la política de INSERT del bucket
      // o la llave no es válida.
      throw const StorageException(
        'Supabase rechazó la imagen: revisa la llave y el permiso para subir al bucket.',
      );
    }
    if (res.statusCode == 413) {
      throw const StorageException('La imagen es demasiado grande.');
    }
    throw StorageException(
      'No se pudo subir la imagen (error ${res.statusCode}).',
    );
  }
}
