class CartItem {
  int productId;
  String productName;
  int barcode;
  double price;
  int quantity;

  CartItem({
    required this.productId,
    required this.productName,
    required this.barcode,
    required this.price,
    this.quantity = 1,
  });

  double get total => price * quantity;

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'barcode': barcode,
      'price': price,
      'quantity': quantity,
    };
  }

  factory CartItem.fromMap(Map<String, dynamic> map) {
    return CartItem(
      productId: map['productId'] as int,
      productName: map['productName'] as String,
      barcode: map['barcode'] as int? ?? 0,
      price: (map['price'] as num).toDouble(),
      quantity: map['quantity'] as int? ?? 1,
    );
  }
}
