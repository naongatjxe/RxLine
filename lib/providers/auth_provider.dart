import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/user.dart';

class AuthProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  Future<bool> login(String username, String password) async {
    final user = await _db.login(username, password);
    if (user != null) {
      _currentUser = user;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> logout() async {
    if (_currentUser != null) {
      await _db.logout(_currentUser!.id!);
      _currentUser = null;
      notifyListeners();
    }
  }

  Future<void> refreshUser() async {
    if (_currentUser != null) {
      _currentUser = await _db.getUser(_currentUser!.id!);
      notifyListeners();
    }
  }
}
