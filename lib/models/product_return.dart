class ProductReturn {
  int? id;
  int productId;
  String productName;
  int quantity;
  String reason;
  String addedBy;
  String date;

  ProductReturn({
    this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.reason,
    this.addedBy = '',
    String? date,
  }) : date = date ?? DateTime.now().toIso8601String();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productId': productId,
      'productName': productName,
      'quantity': quantity,
      'reason': reason,
      'addedBy': addedBy,
      'date': date,
    };
  }

  factory ProductReturn.fromMap(Map<String, dynamic> map) {
    return ProductReturn(
      id: map['id'] as int?,
      productId: map['productId'] as int? ?? 0,
      productName: map['productName'] as String? ?? '',
      quantity: map['quantity'] as int? ?? 0,
      reason: map['reason'] as String? ?? '',
      addedBy: map['addedBy'] as String? ?? '',
      date: map['date'] as String?,
    );
  }
}
