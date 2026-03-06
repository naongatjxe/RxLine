import 'package:flutter/material.dart';
import '../services/license_service.dart';

class LicenseProvider extends ChangeNotifier {
  final LicenseService _service = LicenseService();
  LicenseResult? _result;
  bool _isLoading = true;
  bool _hasBeenLicensed = false;

  LicenseResult? get result => _result;
  bool get isLoading => _isLoading;
  bool get isLicensed => _result?.valid == true;
  bool get needsLicense => !_isLoading && !isLicensed && !_hasBeenLicensed;

  /// Initialize: load public key and check current license
  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    await _service.init();
    _result = await _service.checkLicense();
    if (_result?.valid == true) _hasBeenLicensed = true;

    _isLoading = false;
    notifyListeners();
  }

  /// Install a license from file content
  Future<LicenseResult> installLicense(String content) async {
    final result = await _service.installLicense(content);
    // Re-check after install
    _result = await _service.checkLicense();
    notifyListeners();
    return result;
  }

  /// Re-check the license silently (e.g. on app resume)
  Future<void> recheck() async {
    _result = await _service.checkLicense();
    if (_result?.valid == true) {
      _hasBeenLicensed = true;
    } else if (_result?.status == 'expired') {
      _hasBeenLicensed = false;
    }
    notifyListeners();
  }

  /// Remove the current license
  Future<void> removeLicense() async {
    await _service.removeLicense();
    _result = await _service.checkLicense();
    notifyListeners();
  }

  /// Get the device machine ID
  Future<String> getMachineId() => _service.getMachineId();

  /// Whether to show a warning banner (expiring soon)
  bool get showWarning =>
      _result != null &&
      _result!.valid &&
      (_result!.status == 'warning' ||
          _result!.status == 'critical' ||
          _result!.status == 'notice');
}
