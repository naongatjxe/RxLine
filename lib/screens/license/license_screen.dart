import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/license_provider.dart';
import '../../utils/app_theme.dart';

class LicenseScreen extends StatefulWidget {
  const LicenseScreen({super.key});

  @override
  State<LicenseScreen> createState() => _LicenseScreenState();
}

class _LicenseScreenState extends State<LicenseScreen> {
  bool _isLoading = false;
  String? _statusMessage;
  bool _isError = false;
  String _machineId = '';

  @override
  void initState() {
    super.initState();
    _loadMachineId();
  }

  Future<void> _loadMachineId() async {
    final id = await Provider.of<LicenseProvider>(context, listen: false).getMachineId();
    if (mounted) setState(() => _machineId = id);
  }

  Future<void> _pickAndInstallLicense() async {
    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }

      String content;
      final fileBytes = result.files.single.bytes;
      if (fileBytes != null) {
        content = utf8.decode(fileBytes);
      } else {
        final filePath = result.files.single.path;
        if (filePath == null) {
          setState(() {
            _isLoading = false;
            _statusMessage = 'Could not access the selected file.';
            _isError = true;
          });
          return;
        }
        content = await File(filePath).readAsString();
      }

      if (!mounted) return;
      final licenseProvider = Provider.of<LicenseProvider>(context, listen: false);
      final installResult = await licenseProvider.installLicense(content);

      if (mounted) {
        setState(() {
          _statusMessage = installResult.message;
          _isError = !installResult.valid;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Error: ${e.toString()}';
          _isError = true;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final licenseProvider = Provider.of<LicenseProvider>(context);
    final result = licenseProvider.result;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.primaryGreen, AppTheme.scaffoldBg(context)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Card(
              elevation: 8,
              margin: const EdgeInsets.all(32),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 480),
                padding: const EdgeInsets.all(40),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Icon
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.verified_user,
                        size: 48,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'License Activation',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryText(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'A valid license is required to use RxLine',
                      style: TextStyle(
                        color: AppTheme.secondaryText(context),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Current status
                    if (result != null && result.status != 'missing') ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: result.valid
                              ? AppTheme.primaryGreen.withValues(alpha: 0.1)
                              : AppTheme.dangerRed.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: result.valid
                                ? AppTheme.primaryGreen.withValues(alpha: 0.3)
                                : AppTheme.dangerRed.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              result.valid ? Icons.check_circle : Icons.error,
                              color: result.valid
                                  ? AppTheme.primaryGreen
                                  : AppTheme.dangerRed,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    result.valid ? 'Licensed' : _statusLabel(result.status),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: result.valid
                                          ? AppTheme.primaryGreen
                                          : AppTheme.dangerRed,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    result.message,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.secondaryText(context),
                                    ),
                                  ),
                                  if (result.data != null) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      'Client: ${result.data!['clientName'] ?? 'N/A'}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    if (result.valid)
                                      Text(
                                        '${result.daysRemaining} days remaining',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Status message from install attempt
                    if (_statusMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _isError
                              ? AppTheme.dangerRed.withValues(alpha: 0.1)
                              : AppTheme.primaryGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _isError ? Icons.error_outline : Icons.check_circle,
                              color: _isError
                                  ? AppTheme.dangerRed
                                  : AppTheme.primaryGreen,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _statusMessage!,
                                style: TextStyle(
                                  color: _isError
                                      ? AppTheme.dangerRed
                                      : AppTheme.primaryGreen,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Activate button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _pickAndInstallLicense,
                        icon: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.file_open),
                        label: Text(
                          result?.valid == true
                              ? 'Replace License'
                              : 'Select License File',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),
                    // Machine ID
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withValues(alpha: 0.05)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.devices, size: 18,
                              color: AppTheme.secondaryText(context)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Device ID',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.secondaryText(context),
                                    )),
                                SelectableText(
                                  _machineId.isEmpty ? 'Loading...' : _machineId,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Contact your administrator to obtain a license file.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.secondaryText(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'expired':
        return 'License Expired';
      case 'invalid':
        return 'Invalid License';
      case 'machine_mismatch':
        return 'Wrong Device';
      default:
        return 'Unlicensed';
    }
  }
}
