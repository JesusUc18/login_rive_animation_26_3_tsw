// Clase de dominio Product: refleja el JSON que devuelve la API de Spring Boot
class Product {
  const Product({
    this.productId,
    required this.name,
    required this.categoryId,
    this.categoryName,
    required this.price,
    required this.stock,
    this.active = true,
    this.imageUrl,
  });

  final int? productId;
  final String name;
  final int categoryId;
  final String? categoryName;
  final double price;
  final int stock;
  final bool active;
  final String? imageUrl;

  // Umbral para mostrar el indicador "Poco stock"
  static const int lowStockLimit = 50;

  bool get isLowStock => stock < lowStockLimit;

  bool get isOutOfStock => stock <= 0;

  // Dinero invertido en este producto (precio x unidades)
  double get inventoryValue => price * stock;

  // Copia del producto cambiando solo algunos campos (ej. ajustar stock)
  Product copyWith({int? stock, bool? active}) => Product(
    productId: productId,
    name: name,
    categoryId: categoryId,
    categoryName: categoryName,
    price: price,
    stock: stock ?? this.stock,
    active: active ?? this.active,
    imageUrl: imageUrl,
  );

  factory Product.fromJson(Map<String, dynamic> json) {
    // La categoría viene anidada: { "category": { "category": "Frutas" } }
    final category = json['category'];
    return Product(
      productId: (json['productId'] as num?)?.toInt(),
      name: json['name']?.toString() ?? 'Sin nombre',
      categoryId:
          (json['categoryId'] as num?)?.toInt() ??
          (category is Map
              ? (category['categoryId'] as num?)?.toInt()
              : null) ??
          0,
      categoryName: category is Map ? category['category']?.toString() : null,
      price: num.tryParse(json['price'].toString())?.toDouble() ?? 0,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      active: json['active'] as bool? ?? true,
      imageUrl: json['imageUrl']?.toString(),
    );
  }

  // Cuerpo que se envía en POST y PUT
  Map<String, dynamic> toJson() => {
    if (productId != null) 'productId': productId,
    'name': name,
    'categoryId': categoryId,
    'price': price,
    'stock': stock,
    'active': active,
    'imageUrl': (imageUrl == null || imageUrl!.isEmpty) ? null : imageUrl,
  };
}

// Formatea un precio como $1,234.50
String formatPrice(double value) {
  final parts = value.toStringAsFixed(2).split('.');
  final digits = parts[0].replaceAll('-', '');
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}\$$buffer.${parts[1]}';
}

// Minúsculas y sin acentos, para buscar "atun" y encontrar "Atún"
String normalizeText(String value) {
  const from = 'áàäâéèëêíìïîóòöôúùüûñ';
  const to = 'aaaaeeeeiiiioooouuuun';
  final buffer = StringBuffer();
  for (final ch in value.toLowerCase().trim().split('')) {
    final i = from.indexOf(ch);
    buffer.write(i == -1 ? ch : to[i]);
  }
  return buffer.toString();
}

// true si el nombre contiene todas las palabras buscadas (en cualquier orden)
bool matchesSearch(String name, String query) {
  final words = normalizeText(query).split(RegExp(r'\s+'))
    ..removeWhere((w) => w.isEmpty);
  final target = normalizeText(name);
  return words.every(target.contains);
}
