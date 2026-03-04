import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/settings.dart';

class SettingsProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  StoreSettings _settings = StoreSettings();

  StoreSettings get settings => _settings;

  Future<void> loadSettings() async {
    _settings = await _db.getSettings();
    notifyListeners();
  }

  Future<void> saveSettings(StoreSettings settings) async {
    await _db.saveSettings(settings);
    _settings = settings;
    notifyListeners();
  }

  String get currencySymbol => _settings.currencySymbol;
}
