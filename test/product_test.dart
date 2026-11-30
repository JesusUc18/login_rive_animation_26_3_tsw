import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:login_rive_animation_26_3_tsw/models/product.dart';

void main() {
  test('formatPrice agrega separador de miles y dos decimales', () {
    expect(formatPrice(0), r'$0.00');
    expect(formatPrice(19.5), r'$19.50');
    expect(formatPrice(1234.5), r'$1,234.50');
    expect(formatPrice(1234567), r'$1,234,567.00');
  });

  test(
    'Product.fromJson lee la categoría anidada y poco stock es 5 o menos',
    () {
      final p = Product.fromJson({
        'productId': 7,
        'name': 'Helado',
        'categoryId': 5,
        'price': 19.5,
        'stock': 30,
        'active': true,
        'imageUrl': 'https://x.supabase.co/a.png',
        'category': {'categoryId': 5, 'category': 'Lácteos', 'active': true},
      });
      expect(p.categoryName, 'Lácteos');
      expect(p.isLowStock, isFalse); // 30 unidades ya no es poco stock
      expect(p.copyWith(stock: 5).isLowStock, isTrue);
      expect(p.copyWith(stock: 6).isLowStock, isFalse);
      expect(p.toJson()['imageUrl'], 'https://x.supabase.co/a.png');
    },
  );

  test('la búsqueda ignora acentos, mayúsculas y orden de palabras', () {
    expect(matchesSearch('Atún', 'atun'), isTrue);
    expect(matchesSearch('Café', 'CAFE'), isTrue);
    expect(matchesSearch('Leche de vaca', 'vaca leche'), isTrue);
    expect(matchesSearch('Leche de vaca', 'leche de cabra'), isFalse);
    expect(matchesSearch('Mango', ''), isTrue);
  });

  test('la animación Lottie de éxito es válida', () async {
    final bytes = await File('assets/animations/success_check.json')
        .readAsBytes();
    final composition = await LottieComposition.fromBytes(bytes);
    expect(composition.duration, const Duration(milliseconds: 1500));
    expect(composition.layers, isNotEmpty);
  });
}
