import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:login_rive_animation_26_3_tsw/models/product.dart';

// Cliente de la API de Spring Boot: CRUD completo de /products
class ProductApi {
  // URL base de la API de Spring Boot (puerto 8090)
  // - Web / iOS Simulator / macOS: localhost apunta directo a la computadora
  // - Android (celular por USB o emulador): ejecutar antes en la laptop
  //     adb reverse tcp:8090 tcp:8090
  //   para que localhost:8090 del dispositivo se redirija a la laptop.
  //   Hay que repetirlo si se desconecta el cable o se reinicia adb.
  static const String baseUrl = 'http://localhost:8090';

  static const _timeout = Duration(seconds: 10);
  static const _jsonHeaders = {'Content-Type': 'application/json'};

  static Uri _uri([String path = '']) => Uri.parse('$baseUrl/products$path');

  // GET /products
  static Future<List<Product>> getAll() async {
    final res = await http.get(_uri()).timeout(_timeout);
    _check(res, 200);
    final list = jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
    return list
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // POST /products
  static Future<Product> create(Product product) async {
    final res = await http
        .post(_uri(), headers: _jsonHeaders, body: jsonEncode(product.toJson()))
        .timeout(_timeout);
    _check(res, 201);
    return Product.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
  }

  // PUT /products/{id}
  static Future<Product> update(int id, Product product) async {
    final res = await http
        .put(
          _uri('/$id'),
          headers: _jsonHeaders,
          body: jsonEncode(product.toJson()),
        )
        .timeout(_timeout);
    _check(res, 200);
    return Product.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
  }

  // DELETE /products/{id}
  static Future<void> delete(int id) async {
    final res = await http.delete(_uri('/$id')).timeout(_timeout);
    _check(res, 200);
  }

  static void _check(http.Response res, int expected) {
    if (res.statusCode != expected) {
      throw ProductApiException(res.statusCode);
    }
  }
}

class ProductApiException implements Exception {
  ProductApiException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'La API respondió con el código $statusCode';
}
