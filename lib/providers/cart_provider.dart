import 'dart:convert';
import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../models/transaction.dart';
import '../models/settings.dart';

class CartProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  final List<CartItem> _items = [];
  double _discount = 0;
  String _refNumber = '';
  int? _editingTransactionId;

  List<CartItem> get items => List.unmodifiable(_items);
  double get discount => _discount;
  String get refNumber => _refNumber;
  int? get editingTransactionId => _editingTransactionId;

  int get totalItems => _items.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal => _items.fold(0.0, (sum, item) => sum + item.total);

  double calculateTax(StoreSettings settings) {
    if (!settings.chargeTax) return 0;
    return (subtotal - _discount) * (settings.taxPercentage / 100);
  }

  double calculateTotal(StoreSettings settings) {
    return subtotal - _discount + calculateTax(settings);
  }

  void addItem(Product product) {
    final existingIndex =
        _items.indexWhere((item) => item.productId == product.id);
    if (existingIndex >= 0) {
      // Check stock
      if (product.stock == 1 && _items[existingIndex].quantity >= product.quantity) {
        return; // Can't add more than available stock
      }
      _items[existingIndex].quantity++;
    } else {
      _items.add(CartItem(
        productId: product.id!,
        productName: product.name,
        barcode: product.barcode,
        price: product.price,
        quantity: 1,
      ));
    }
    notifyListeners();
  }

  void incrementQuantity(int index, Product? product) {
    if (index >= 0 && index < _items.length) {
      if (product != null &&
          product.stock == 1 &&
          _items[index].quantity >= product.quantity) {
        return;
      }
      _items[index].quantity++;
      notifyListeners();
    }
  }

  void decrementQuantity(int index) {
    if (index >= 0 && index < _items.length) {
      if (_items[index].quantity > 1) {
        _items[index].quantity--;
        notifyListeners();
      }
    }
  }

  void removeItem(int index) {
    if (index >= 0 && index < _items.length) {
      _items.removeAt(index);
      notifyListeners();
    }
  }

  void setDiscount(double discount) {
    _discount = discount;
    notifyListeners();
  }

  void setRefNumber(String ref) {
    _refNumber = ref;
    notifyListeners();
  }

  void loadFromTransaction(Transaction transaction) {
    _items.clear();
    _items.addAll(transaction.cartItems);
    _discount = transaction.discount;
    _refNumber = transaction.refNumber;
    _editingTransactionId = transaction.id;
    notifyListeners();
  }

  Future<Transaction> submitOrder({
    required StoreSettings settings,
    required int userId,
    required String userName,
    required int status,
    required double paid,
    required String paymentType,
    String paymentInfo = '',
  }) async {
    final total = calculateTotal(settings);
    final change = paid >= total ? paid - total : 0.0;

    final transaction = Transaction(
      id: _editingTransactionId,
      orderId: DateTime.now().millisecondsSinceEpoch.toString(),
      refNumber: _refNumber,
      discount: _discount,
      customer: 'Walk in customer',
      customerId: 0,
      status: status,
      subtotal: subtotal,
      tax: calculateTax(settings),
      total: total,
      paid: paid,
      change: change,
      paymentType: paymentType,
      paymentInfo: paymentInfo,
      items: jsonEncode(_items.map((e) => e.toMap()).toList()),
      date: DateTime.now().toIso8601String(),
      userId: userId,
      userName: userName,
      till: 1,
    );

    if (_editingTransactionId != null) {
      await _db.updateTransaction(transaction);
    } else {
      final id = await _db.insertTransaction(transaction);
      transaction.id = id;
    }

    // Decrement inventory if paid
    if (status == 1 && paid >= total) {
      await _db.decrementInventory(
        _items.map((item) => {
              'productId': item.productId,
              'quantity': item.quantity,
            }).toList(),
      );
    }

    return transaction;
  }

  Future<Transaction> holdOrder({
    required StoreSettings settings,
    required int userId,
    required String userName,
  }) async {
    return submitOrder(
      settings: settings,
      userId: userId,
      userName: userName,
      status: 0,
      paid: 0,
      paymentType: 'Cash',
    );
  }

  void clearCart() {
    _items.clear();
    _discount = 0;
    _refNumber = '';
    _editingTransactionId = null;
    notifyListeners();
  }
}
