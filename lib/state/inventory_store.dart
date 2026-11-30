import 'package:flutter/foundation.dart';
import 'package:login_rive_animation_26_3_tsw/models/product.dart';
import 'package:login_rive_animation_26_3_tsw/services/product_api.dart';

/// Estado compartido del inventario.
/// Lo usan el Resumen y el Inventario para no pedir los productos dos veces.
/// Las pantallas lo escuchan con ListenableBuilder.
class InventoryStore extends ChangeNotifier {
  List<Product> products = [];
  bool loading = false;
  bool hasError = false;
  bool loadedOnce = false;

  /// Filtro "Solo alertas" del inventario (lo activa el Resumen).
  bool alertsOnly = false;

  void setAlertsOnly(bool value) {
    alertsOnly = value;
    notifyListeners();
  }

  // GET /products
  Future<void> load() async {
    loading = true;
    hasError = false;
    notifyListeners();
    try {
      products = await ProductApi.getAll();
      loadedOnce = true;
    } catch (_) {
      hasError = true;
    }
    loading = false;
    notifyListeners();
  }

  // DELETE /products/{id}
  Future<void> delete(Product product) async {
    await ProductApi.delete(product.productId!);
    products.removeWhere((p) => p.productId == product.productId);
    notifyListeners();
  }

  // PUT /products/{id} cambiando solo el stock
  Future<void> setStock(Product product, int stock) async {
    final updated = await ProductApi.update(
      product.productId!,
      product.copyWith(stock: stock),
    );
    final i = products.indexWhere((p) => p.productId == product.productId);
    // La API puede no regresar la categoría anidada: conservamos el nombre
    if (i != -1) products[i] = product.copyWith(stock: updated.stock);
    notifyListeners();
  }

  Product? byId(int? id) {
    for (final p in products) {
      if (p.productId == id) return p;
    }
    return null;
  }

  // ---------- Métricas para el Resumen ----------

  /// Categorías presentes: id -> nombre (ordenadas por nombre)
  Map<int, String> get categories {
    final entries = {
      for (final p in products)
        p.categoryId: p.categoryName ?? 'Categoría ${p.categoryId}',
    }.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    return Map.fromEntries(entries);
  }

  int get activeCount => products.where((p) => p.active).length;

  int get totalUnits => products.fold(0, (sum, p) => sum + p.stock);

  double get inventoryValue =>
      products.fold(0.0, (sum, p) => sum + p.inventoryValue);

  /// Productos agotados o con poco stock, del que tiene menos al que tiene más
  List<Product> get alerts =>
      products.where((p) => p.isLowStock).toList()
        ..sort((a, b) => a.stock.compareTo(b.stock));

  int get outOfStockCount => products.where((p) => p.isOutOfStock).length;
}

/// Instancia única que comparte toda la app.
final inventoryStore = InventoryStore();
