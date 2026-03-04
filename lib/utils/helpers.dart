import 'package:intl/intl.dart';

String moneyFormat(double amount) {
  final formatter = NumberFormat('#,##0.00');
  return formatter.format(amount);
}

String formatDate(String? isoDate) {
  if (isoDate == null || isoDate.isEmpty) return '';
  try {
    final date = DateTime.parse(isoDate);
    return DateFormat('dd MMM yyyy').format(date);
  } catch (_) {
    return isoDate;
  }
}

String formatDateTime(String? isoDate) {
  if (isoDate == null || isoDate.isEmpty) return '';
  try {
    final date = DateTime.parse(isoDate);
    return DateFormat('dd MMM yyyy HH:mm').format(date);
  } catch (_) {
    return isoDate;
  }
}

bool isExpired(String? expirationDate) {
  if (expirationDate == null || expirationDate.isEmpty) return false;
  try {
    final expiry = DateTime.parse(expirationDate);
    return DateTime.now().isAfter(expiry);
  } catch (_) {
    return false;
  }
}

int daysToExpire(String? expirationDate) {
  if (expirationDate == null || expirationDate.isEmpty) return -1;
  try {
    final expiry = DateTime.parse(expirationDate);
    return expiry.difference(DateTime.now()).inDays;
  } catch (_) {
    return -1;
  }
}
