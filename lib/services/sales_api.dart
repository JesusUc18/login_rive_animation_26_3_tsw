import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:login_rive_animation_26_3_tsw/models/sale.dart';
import 'package:login_rive_animation_26_3_tsw/services/product_api.dart';

// Cliente de la API de ventas (/purchases) de Spring Boot
class SalesApi {
  static const _timeout = Duration(seconds: 10);

  static Uri _uri(String path) =>
      Uri.parse('${ProductApi.baseUrl}/purchases$path');

  // GET /purchases/all
  static Future<List<Sale>> getAll() async {
    final res = await http.get(_uri('/all')).timeout(_timeout);
    if (res.statusCode != 200) throw ProductApiException(res.statusCode);
    final list = jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
    return list.map((e) => Sale.fromJson(e as Map<String, dynamic>)).toList();
  }

  // POST /purchases/save (el backend descuenta el stock)
  static Future<Sale> create(Sale sale) async {
    final res = await http
        .post(
          _uri('/save'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(sale.toJson()),
        )
        .timeout(_timeout);
    if (res.statusCode != 201) throw ProductApiException(res.statusCode);
    return Sale.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
  }
}
