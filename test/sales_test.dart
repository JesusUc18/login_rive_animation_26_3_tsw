import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:login_rive_animation_26_3_tsw/models/product.dart';
import 'package:login_rive_animation_26_3_tsw/models/sale.dart';
import 'package:login_rive_animation_26_3_tsw/screens/checkout_screen.dart';
import 'package:login_rive_animation_26_3_tsw/screens/pos_screen.dart';
import 'package:login_rive_animation_26_3_tsw/screens/sales_screen.dart';
import 'package:login_rive_animation_26_3_tsw/state/inventory_store.dart';
import 'package:login_rive_animation_26_3_tsw/state/sales_store.dart';

const _arroz = Product(
  productId: 43,
  name: 'Arroz',
  categoryId: 1,
  categoryName: 'Despensa',
  price: 25,
  stock: 3,
);
const _cafe = Product(
  productId: 50,
  name: 'Café',
  categoryId: 1,
  categoryName: 'Despensa',
  price: 80,
  stock: 0,
);

void main() {
  setUp(() {
    cartStore.clear();
    inventoryStore
      ..products = [_arroz, _cafe]
      ..loadedOnce = true;
  });

  test('el carrito no deja vender más de lo que hay en stock', () {
    expect(cartStore.add(_arroz), isTrue);
    expect(cartStore.add(_arroz), isTrue);
    expect(cartStore.add(_arroz), isTrue);
    expect(cartStore.add(_arroz), isFalse); // solo hay 3
    expect(cartStore.add(_cafe), isFalse); // agotado
    expect(cartStore.units, 3);
    expect(cartStore.total, 75);
  });

  test('la venta en efectivo guarda lo recibido y calcula el cambio', () {
    cartStore
      ..add(_arroz)
      ..add(_arroz);
    final sale = cartStore.toSale(paymentMethod: Sale.cash, received: 100);
    expect(sale.total, 50);
    expect(sale.change, 50);

    final json = sale.toJson();
    expect(json['clientId'], 'MOSTRADOR');
    expect(json['items'], [
      {'productId': 43, 'quantity': 2, 'total': 50.0, 'active': true},
    ]);

    // Ida y vuelta: lo que regresa el backend se lee igual
    final back = Sale.fromJson({...json, 'purchaseId': 9});
    expect(back.id, 9);
    expect(back.received, 100);
    expect(back.change, 50);
  });

  test('montos rápidos: exacto, redondeo y billetes mayores', () {
    expect(suggestedPayments(37.5), [37.5, 40, 50, 100, 200]);
    expect(suggestedPayments(50), [50, 100, 200, 500, 1000]);
  });

  group('pantallas en un teléfono de 360 px', () {
    Future<void> pump(WidgetTester tester, Widget screen) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pump();
    }

    testWidgets('Vender muestra productos y la barra de cobrar', (
      tester,
    ) async {
      cartStore.add(_arroz);
      await pump(tester, const PosScreen());
      expect(find.text('Arroz'), findsOneWidget);
      expect(find.text('Agotado'), findsOneWidget);
      expect(find.text('Cobrar'), findsOneWidget);
    });

    testWidgets('Cobrar calcula el cambio con el botón de billete', (
      tester,
    ) async {
      cartStore
        ..add(_arroz)
        ..add(_arroz);
      await pump(tester, const CheckoutScreen());
      expect(find.text('Total a cobrar'), findsOneWidget);
      await tester.tap(find.text('\$100.00'));
      await tester.pump();
      expect(find.text('\$50.00'), findsWidgets); // total y cambio
      expect(find.textContaining('Registrar venta'), findsOneWidget);
    });

    testWidgets('Ventas agrupa por día', (tester) async {
      salesStore
        ..loadedOnce = true
        ..sales = [
          Sale(
            id: 1,
            date: DateTime.now(),
            paymentMethod: Sale.cash,
            received: 100,
            items: const [SaleItem(productId: 43, quantity: 2, total: 50)],
          ),
        ];
      await pump(tester, SalesScreen(onGoSell: () {}));
      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('Vendido hoy'), findsOneWidget);
    });
  });
}
