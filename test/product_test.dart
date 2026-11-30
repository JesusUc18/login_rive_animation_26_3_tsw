import 'package:flutter_test/flutter_test.dart';
import 'package:login_rive_animation_26_3_tsw/models/product.dart';

void main() {
  test('formatPrice agrega separador de miles y dos decimales', () {
    expect(formatPrice(0), r'$0.00');
    expect(formatPrice(19.5), r'$19.50');
    expect(formatPrice(1234.5), r'$1,234.50');
    expect(formatPrice(1234567), r'$1,234,567.00');
  });

  test('Product.fromJson lee la categoría anidada y detecta poco stock', () {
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
    expect(p.isLowStock, isTrue);
    expect(p.toJson()['imageUrl'], 'https://x.supabase.co/a.png');
  });
}
