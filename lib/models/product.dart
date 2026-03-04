class Product {
  int? id;
  String name;
  int barcode;
  String category;
  double price;
  int quantity;
  int minStock;
  int stock; // 0 = stock check disabled, 1 = enabled
  String expirationDate;
  String img;
  DateTime createdAt;

  Product({
    this.id,
    required this.name,
    required this.barcode,
    required this.category,
    required this.price,
    this.quantity = 0,
    this.minStock = 1,
    this.stock = 1,
    this.expirationDate = '',
    this.img = '',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'barcode': barcode,
      'category': category,
      'price': price,
      'quantity': quantity,
      'minStock': minStock,
      'stock': stock,
      'expirationDate': expirationDate,
      'img': img,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      barcode: map['barcode'] as int? ?? 0,
      category: map['category'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      quantity: map['quantity'] as int? ?? 0,
      minStock: map['minStock'] as int? ?? 1,
      stock: map['stock'] as int? ?? 1,
      expirationDate: map['expirationDate'] as String? ?? '',
      img: map['img'] as String? ?? '',
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : DateTime.now(),
    );
  }

  Product copyWith({
    int? id,
    String? name,
    int? barcode,
    String? category,
    double? price,
    int? quantity,
    int? minStock,
    int? stock,
    String? expirationDate,
    String? img,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      category: category ?? this.category,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      minStock: minStock ?? this.minStock,
      stock: stock ?? this.stock,
      expirationDate: expirationDate ?? this.expirationDate,
      img: img ?? this.img,
      createdAt: createdAt,
    );
  }

  bool get isExpired {
    if (expirationDate.isEmpty) return false;
    try {
      final expiry = DateTime.parse(expirationDate);
      return DateTime.now().isAfter(expiry);
    } catch (_) {
      return false;
    }
  }

  int get daysToExpire {
    if (expirationDate.isEmpty) return -1;
    try {
      final expiry = DateTime.parse(expirationDate);
      return expiry.difference(DateTime.now()).inDays;
    } catch (_) {
      return -1;
    }
  }

  /// 0 = no stock, -1 = low stock, 1 = normal
  int get stockStatus {
    if (quantity <= 0) return 0;
    if (quantity <= minStock) return -1;
    return 1;
  }
}
