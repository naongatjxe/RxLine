class Restock {
  int? id;
  int productId;
  String productName;
  int quantity;
  String supplier;
  double cost;
  String addedBy;
  String date;

  Restock({
    this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    this.supplier = '',
    this.cost = 0,
    this.addedBy = '',
    String? date,
  }) : date = date ?? DateTime.now().toIso8601String();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productId': productId,
      'productName': productName,
      'quantity': quantity,
      'supplier': supplier,
      'cost': cost,
      'addedBy': addedBy,
      'date': date,
    };
  }

  factory Restock.fromMap(Map<String, dynamic> map) {
    return Restock(
      id: map['id'] as int?,
      productId: map['productId'] as int? ?? 0,
      productName: map['productName'] as String? ?? '',
      quantity: map['quantity'] as int? ?? 0,
      supplier: map['supplier'] as String? ?? '',
      cost: (map['cost'] as num?)?.toDouble() ?? 0,
      addedBy: map['addedBy'] as String? ?? '',
      date: map['date'] as String?,
    );
  }
}
