import 'package:flutter/foundation.dart';
import 'package:login_rive_animation_26_3_tsw/models/product.dart';
import 'package:login_rive_animation_26_3_tsw/models/sale.dart';
import 'package:login_rive_animation_26_3_tsw/services/sales_api.dart';

/// Un renglón del carrito: producto + cuántas piezas lleva
class CartLine {
  CartLine(this.product, this.quantity);

  Product product;
  int quantity;

  double get subtotal => product.price * quantity;
}

/// Carrito de la venta que se está cobrando
class CartStore extends ChangeNotifier {
  final Map<int, CartLine> _lines = {};

  List<CartLine> get lines => _lines.values.toList();

  bool get isEmpty => _lines.isEmpty;

  int get units => _lines.values.fold(0, (sum, l) => sum + l.quantity);

  double get total => _lines.values.fold(0.0, (sum, l) => sum + l.subtotal);

  int quantityOf(Product p) => _lines[p.productId]?.quantity ?? 0;

  /// Agrega una pieza. Regresa false si ya no hay más stock.
  bool add(Product p) {
    final current = quantityOf(p);
    if (current >= p.stock) return false;
    _lines[p.productId!] = CartLine(p, current + 1);
    notifyListeners();
    return true;
  }

  /// Cambia la cantidad (0 = quitar del carrito). Respeta el stock.
  void setQuantity(Product p, int quantity) {
    final q = quantity.clamp(0, p.stock);
    if (q == 0) {
      _lines.remove(p.productId);
    } else {
      _lines[p.productId!] = CartLine(p, q);
    }
    notifyListeners();
  }

  void clear() {
    _lines.clear();
    notifyListeners();
  }

  /// Convierte el carrito en una venta lista para enviar al backend
  Sale toSale({required String paymentMethod, double? received}) => Sale(
    date: DateTime.now(),
    paymentMethod: paymentMethod,
    received: received,
    items: [
      for (final l in _lines.values)
        SaleItem(
          productId: l.product.productId!,
          quantity: l.quantity,
          total: double.parse(l.subtotal.toStringAsFixed(2)),
        ),
    ],
  );
}

/// Historial de ventas
class SalesStore extends ChangeNotifier {
  List<Sale> sales = [];
  bool loading = false;
  bool hasError = false;
  bool loadedOnce = false;

  // GET /purchases/all (más recientes primero)
  Future<void> load() async {
    loading = true;
    hasError = false;
    notifyListeners();
    try {
      sales = await SalesApi.getAll()
        ..sort((a, b) => b.date.compareTo(a.date));
      loadedOnce = true;
    } catch (_) {
      hasError = true;
    }
    loading = false;
    notifyListeners();
  }

  // POST /purchases/save
  Future<Sale> register(Sale sale) async {
    final saved = await SalesApi.create(sale);
    // Conservamos el "recibido" por si el backend no regresa el comentario
    final withReceived = Sale(
      id: saved.id,
      date: saved.date,
      paymentMethod: saved.paymentMethod,
      items: saved.items,
      received: saved.received ?? sale.received,
    );
    sales.insert(0, withReceived);
    notifyListeners();
    return withReceived;
  }

  static bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  List<Sale> get today => sales.where((s) => _isToday(s.date)).toList();

  double get todayTotal => today.fold(0.0, (sum, s) => sum + s.total);
}

final cartStore = CartStore();
final salesStore = SalesStore();
