// Venta registrada en el backend (/purchases).
// En la base de datos se guarda en las tablas compras y compras_productos.

/// Producto vendido dentro de una venta
class SaleItem {
  const SaleItem({
    required this.productId,
    required this.quantity,
    required this.total,
  });

  final int productId;
  final int quantity;
  final double total; // precio x cantidad

  factory SaleItem.fromJson(Map<String, dynamic> json) => SaleItem(
    productId: (json['productId'] as num?)?.toInt() ?? 0,
    quantity: (json['quantity'] as num?)?.toInt() ?? 0,
    total: num.tryParse(json['total'].toString())?.toDouble() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'quantity': quantity,
    'total': total,
    'active': true,
  };
}

class Sale {
  const Sale({
    this.id,
    required this.date,
    required this.paymentMethod,
    required this.items,
    this.received,
  });

  /// Todas las ventas de mostrador usan este cliente
  static const counterClientId = 'MOSTRADOR';
  static const cash = 'E'; // efectivo
  static const card = 'T'; // tarjeta

  final int? id;
  final DateTime date;
  final String paymentMethod;
  final List<SaleItem> items;

  /// Con cuánto pagó el cliente (solo en efectivo)
  final double? received;

  bool get isCash => paymentMethod == cash;

  double get total => items.fold(0, (sum, i) => sum + i.total);

  int get units => items.fold(0, (sum, i) => sum + i.quantity);

  double? get change => received == null ? null : received! - total;

  // El monto recibido y el cambio se guardan en el comentario de la compra
  static final _receivedPattern = RegExp(r'Recibido: \$?([\d.]+)');

  factory Sale.fromJson(Map<String, dynamic> json) {
    final comment = json['comment']?.toString() ?? '';
    final match = _receivedPattern.firstMatch(comment);
    return Sale(
      id: (json['purchaseId'] as num?)?.toInt(),
      // LocalDateTime sin zona horaria: se interpreta como hora local
      date:
          DateTime.tryParse(json['date']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      paymentMethod: json['paymentMethod']?.toString() ?? cash,
      items: [
        for (final i in (json['items'] as List<dynamic>? ?? []))
          SaleItem.fromJson(i as Map<String, dynamic>),
      ],
      received: match == null ? null : double.tryParse(match.group(1)!),
    );
  }

  Map<String, dynamic> toJson() => {
    'clientId': counterClientId,
    'date': date.toIso8601String(),
    'paymentMethod': paymentMethod,
    'comment': received == null
        ? 'Pago con tarjeta'
        : 'Recibido: ${received!.toStringAsFixed(2)} | '
              'Cambio: ${change!.toStringAsFixed(2)}',
    'state': 'P',
    'items': [for (final i in items) i.toJson()],
  };
}
