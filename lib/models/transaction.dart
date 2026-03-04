import 'dart:convert';
import 'cart_item.dart';

class Transaction {
  int? id;
  String orderId;
  String refNumber;
  double discount;
  String customer;
  int customerId;
  int status; // 0 = hold/unpaid, 1 = paid
  double subtotal;
  double tax;
  double total;
  double paid;
  double change;
  String paymentType; // "Cash" or "Card"
  String paymentInfo;
  String items; // JSON string of cart items
  String date;
  int userId;
  String userName;
  int till;

  Transaction({
    this.id,
    required this.orderId,
    this.refNumber = '',
    this.discount = 0,
    this.customer = 'Walk in customer',
    this.customerId = 0,
    this.status = 0,
    this.subtotal = 0,
    this.total = 0,
    this.tax = 0,
    this.paid = 0,
    this.change = 0,
    this.paymentType = 'Cash',
    this.paymentInfo = '',
    this.items = '[]',
    String? date,
    this.userId = 0,
    this.userName = '',
    this.till = 1,
  }) : date = date ?? DateTime.now().toIso8601String();

  List<CartItem> get cartItems {
    try {
      final list = jsonDecode(items) as List;
      return list.map((e) => CartItem.fromMap(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  set cartItemsList(List<CartItem> cartItems) {
    items = jsonEncode(cartItems.map((e) => e.toMap()).toList());
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'orderId': orderId,
      'refNumber': refNumber,
      'discount': discount,
      'customer': customer,
      'customerId': customerId,
      'status': status,
      'subtotal': subtotal,
      'tax': tax,
      'total': total,
      'paid': paid,
      'change_amount': change,
      'paymentType': paymentType,
      'paymentInfo': paymentInfo,
      'items': items,
      'date': date,
      'userId': userId,
      'userName': userName,
      'till': till,
    };
  }

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'] as int?,
      orderId: map['orderId'] as String? ?? '',
      refNumber: map['refNumber'] as String? ?? '',
      discount: (map['discount'] as num?)?.toDouble() ?? 0,
      customer: map['customer'] as String? ?? 'Walk in customer',
      customerId: map['customerId'] as int? ?? 0,
      status: map['status'] as int? ?? 0,
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0,
      tax: (map['tax'] as num?)?.toDouble() ?? 0,
      total: (map['total'] as num?)?.toDouble() ?? 0,
      paid: (map['paid'] as num?)?.toDouble() ?? 0,
      change: (map['change_amount'] as num?)?.toDouble() ?? 0,
      paymentType: map['paymentType'] as String? ?? 'Cash',
      paymentInfo: map['paymentInfo'] as String? ?? '',
      items: map['items'] as String? ?? '[]',
      date: map['date'] as String?,
      userId: map['userId'] as int? ?? 0,
      userName: map['userName'] as String? ?? '',
      till: map['till'] as int? ?? 1,
    );
  }
}
