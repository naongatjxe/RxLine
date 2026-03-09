import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pointycastle/pointycastle.dart';
import 'package:pointycastle/signers/rsa_signer.dart';

/// License validation result
class LicenseResult {
  final bool valid;
  final String status; // missing, invalid, expired, machine_mismatch, active, warning, critical, notice, info
  final String message;
  final int daysRemaining;
  final Map<String, dynamic>? data;

  LicenseResult({
    required this.valid,
    required this.status,
    required this.message,
    this.daysRemaining = 0,
    this.data,
  });
}

class LicenseService {
  static final LicenseService _instance = LicenseService._internal();
  factory LicenseService() => _instance;
  LicenseService._internal();

  RSAPublicKey? _publicKey;

  /// Load the public key from bundled assets
  Future<void> init() async {
    final pemString = await rootBundle.loadString('assets/public.pem');
    _publicKey = _parsePublicKeyFromPem(pemString);
  }

  /// Get the path where the license file is stored
  Future<String> _getLicensePath() async {
    final dir = await getApplicationDocumentsDirectory();
    final licDir = Directory('${dir.path}/license');
    if (!await licDir.exists()) {
      await licDir.create(recursive: true);
    }
    return '${licDir.path}/license.lic';
  }

  /// Read and parse the installed license file
  Future<Map<String, dynamic>?> readLicense() async {
    try {
      final path = await _getLicensePath();
      final file = File(path);
      if (!await file.exists()) return null;
      final content = await file.readAsString();
      return jsonDecode(content) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Verify the RSA-SHA256 signature of a license object
  bool verifySignature(Map<String, dynamic> licenseObj) {
    if (_publicKey == null) return false;
    if (!licenseObj.containsKey('data') || !licenseObj.containsKey('signature')) {
      return false;
    }

    try {
      // Recreate the payload exactly as the Node.js generator does
      final payload = const JsonEncoder.withIndent('  ').convert(licenseObj['data']);
      final payloadBytes = Uint8List.fromList(utf8.encode(payload));
      final signatureBytes = base64Decode(licenseObj['signature'] as String);

      final signer = RSASigner(Digest('SHA-256'), '0609608648016503040201');
      signer.init(false, PublicKeyParameter<RSAPublicKey>(_publicKey!));
      
      return signer.verifySignature(
        payloadBytes,
        RSASignature(Uint8List.fromList(signatureBytes)),
      );
    } catch (e) {
      return false;
    }
  }

  /// Get the device's unique machine ID
  Future<String> getMachineId() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final android = await deviceInfo.androidInfo;
        return android.id;
      } else if (Platform.isWindows) {
        final windows = await deviceInfo.windowsInfo;
        return windows.deviceId;
      } else if (Platform.isMacOS) {
        final macos = await deviceInfo.macOsInfo;
        return macos.systemGUID ?? 'unknown';
      } else if (Platform.isLinux) {
        final linux = await deviceInfo.linuxInfo;
        return linux.machineId ?? 'unknown';
      } else if (Platform.isIOS) {
        final ios = await deviceInfo.iosInfo;
        return ios.identifierForVendor ?? 'unknown';
      }
      return 'unknown';
    } catch (_) {
      return 'unknown';
    }
  }

  /// Validate a license object completely (signature + expiry + machine ID)
  Future<LicenseResult> validateLicense(Map<String, dynamic>? licenseObj) async {
    if (licenseObj == null) {
      return LicenseResult(
        valid: false,
        status: 'missing',
        message: 'No license installed. Please activate your RxLine license.',
      );
    }

    if (!verifySignature(licenseObj)) {
      return LicenseResult(
        valid: false,
        status: 'invalid',
        message: 'License file is invalid or has been tampered with.',
      );
    }

    final data = licenseObj['data'] as Map<String, dynamic>;

    // Check machine ID if the license has one set
    if (data.containsKey('machineId') && data['machineId'] != null) {
      final machineId = await getMachineId();
      if (data['machineId'] != machineId) {
        return LicenseResult(
          valid: false,
          status: 'machine_mismatch',
          message: 'This license is not valid for this device.',
          data: data,
        );
      }
    }

    // Check expiry
    final now = DateTime.now();
    final expiry = DateTime.parse(data['expiresAt'] as String);
    final daysRemaining = expiry.difference(now).inDays + 1; // +1 to match JS Math.ceil

    if (daysRemaining <= 0) {
      return LicenseResult(
        valid: false,
        status: 'expired',
        message: 'Your license expired on ${_formatDate(expiry)}. Please contact your administrator.',
        daysRemaining: 0,
        data: data,
      );
    }

    // Warning thresholds
    String status = 'active';
    String message = 'License is active.';

    if (daysRemaining <= 3) {
      status = 'critical';
      message = 'Your license expires in $daysRemaining day(s)! Contact your administrator immediately.';
    } else if (daysRemaining <= 7) {
      status = 'warning';
      message = 'Your license expires in $daysRemaining days. Please contact your administrator.';
    } else if (daysRemaining <= 14) {
      status = 'notice';
      message = 'Your license expires in $daysRemaining days. Consider renewing soon.';
    } else if (daysRemaining <= 30) {
      status = 'info';
      message = 'Your license expires in $daysRemaining days.';
    }

    return LicenseResult(
      valid: true,
      status: status,
      message: message,
      daysRemaining: daysRemaining,
      data: data,
    );
  }

  /// Install a license from file content string
  Future<LicenseResult> installLicense(String licenseContent) async {
    try {
      final licenseObj = jsonDecode(licenseContent) as Map<String, dynamic>;
      final validation = await validateLicense(licenseObj);

      if (validation.status == 'invalid') {
        return LicenseResult(
          valid: false,
          status: 'invalid',
          message: 'Invalid license file. Signature verification failed.',
        );
      }

      if (validation.status == 'expired') {
        return LicenseResult(
          valid: false,
          status: 'expired',
          message: 'This license has already expired.',
        );
      }

      // Save the license
      final path = await _getLicensePath();
      final file = File(path);
      await file.writeAsString(licenseContent);

      final data = licenseObj['data'] as Map<String, dynamic>;
      return LicenseResult(
        valid: true,
        status: validation.status,
        message: 'License activated for "${data['clientName']}". Valid until ${_formatDate(DateTime.parse(data['expiresAt']))}.',
        daysRemaining: validation.daysRemaining,
        data: data,
      );
    } catch (e) {
      return LicenseResult(
        valid: false,
        status: 'invalid',
        message: 'Failed to install license: ${e.toString()}',
      );
    }
  }

  /// Check the current license status
  Future<LicenseResult> checkLicense() async {
    final licenseObj = await readLicense();
    return validateLicense(licenseObj);
  }

  /// Remove the installed license
  Future<void> removeLicense() async {
    final path = await _getLicensePath();
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  // ─── PEM Parsing ──────────────────────────────────────

  RSAPublicKey _parsePublicKeyFromPem(String pem) {
    final lines = pem
        .split('\n')
        .where((line) => !line.startsWith('-----') && line.trim().isNotEmpty)
        .join();
    final bytes = base64Decode(lines);
    
    // Parse ASN.1 DER-encoded public key
    final asn1Parser = ASN1Parser(Uint8List.fromList(bytes));
    final topLevel = asn1Parser.nextObject() as ASN1Sequence;
    
    // SubjectPublicKeyInfo contains AlgorithmIdentifier + BitString
    final bitString = topLevel.elements![1] as ASN1BitString;
    final publicKeyBytes = Uint8List.fromList(bitString.stringValues!);
    
    final publicKeyParser = ASN1Parser(publicKeyBytes);
    final publicKeySeq = publicKeyParser.nextObject() as ASN1Sequence;
    
    final modulus = (publicKeySeq.elements![0] as ASN1Integer).integer!;
    final exponent = (publicKeySeq.elements![1] as ASN1Integer).integer!;
    
    return RSAPublicKey(modulus, exponent);
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
