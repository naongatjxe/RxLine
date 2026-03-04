import 'dart:async';
import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/product.dart';

/// Represents an in-app notification alert.
class AppNotification {
  final String title;
  final String message;
  final NotificationType type;
  final Product product;
  final DateTime createdAt;

  AppNotification({
    required this.title,
    required this.message,
    required this.type,
    required this.product,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}

enum NotificationType { expired, expiringSoon }

class NotificationProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();

  List<AppNotification> _notifications = [];
  List<AppNotification> get notifications => _notifications;

  int get unreadCount => _notifications.length;
  bool get hasNotifications => _notifications.isNotEmpty;

  Timer? _refreshTimer;

  /// Load notifications — checks DB for expired & expiring-soon products.
  Future<void> checkNotifications() async {
    final List<AppNotification> alerts = [];

    // Products already expired
    final expired = await _db.getExpiredProducts();
    for (final p in expired) {
      alerts.add(AppNotification(
        title: 'Product Expired',
        message: '${p.name} expired on ${p.expirationDate}',
        type: NotificationType.expired,
        product: p,
      ));
    }

    // Products expiring within 30 days
    final expiring = await _db.getExpiringProducts(days: 30);
    for (final p in expiring) {
      final days = p.daysToExpire;
      final daysText = days <= 0 ? 'today' : 'in $days day${days == 1 ? '' : 's'}';
      alerts.add(AppNotification(
        title: 'Expiring Soon',
        message: '${p.name} expires $daysText (${p.expirationDate})',
        type: NotificationType.expiringSoon,
        product: p,
      ));
    }

    _notifications = alerts;
    notifyListeners();
  }

  /// Start periodic check (every 1 hour) and do an initial check.
  void startPeriodicCheck() {
    checkNotifications();
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      const Duration(hours: 1),
      (_) => checkNotifications(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}
