import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/license_provider.dart';
import '../../utils/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.login(
      _usernameController.text.trim(),
      _passwordController.text,
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (!success) {
        setState(() => _error = 'Incorrect username or password');
      }
    }
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.local_pharmacy,
                  color: AppTheme.primaryGreen, size: 24),
            ),
            const SizedBox(width: 12),
            const Text('About RxLine'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.person, size: 18, color: AppTheme.secondaryText(ctx)),
                const SizedBox(width: 8),
                const Text('Developer: Naonga Gondwe',
                    style: TextStyle(fontSize: 14)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.business, size: 18, color: AppTheme.secondaryText(ctx)),
                const SizedBox(width: 8),
                const Text('Company: CommandLine',
                    style: TextStyle(fontSize: 14)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.phone, size: 18, color: AppTheme.secondaryText(ctx)),
                const SizedBox(width: 8),
                const Text('Phone: +260 77 272 7630',
                    style: TextStyle(fontSize: 14)),
              ],
            ),
            const SizedBox(height: 16),
            _buildLicenseInfo(ctx),
            const SizedBox(height: 12),
            Center(
              child: Text('Version 1.0.0',
                  style: TextStyle(fontSize: 12, color: AppTheme.secondaryText(ctx))),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildLicenseInfo(BuildContext context) {
    final license = Provider.of<LicenseProvider>(context, listen: false);
    final result = license.result;

    if (result == null || result.data == null) {
      return const SizedBox.shrink();
    }

    final data = result.data!;
    final clientName = data['clientName'] ?? 'N/A';
    final expiresAt = data['expiresAt'] as String?;
    final daysLeft = result.daysRemaining;

    Color statusColor;
    String statusText;
    IconData statusIcon;

    if (!result.valid) {
      statusColor = AppTheme.dangerRed;
      statusText = 'Expired';
      statusIcon = Icons.cancel;
    } else if (daysLeft <= 7) {
      statusColor = AppTheme.dangerRed;
      statusText = '$daysLeft day(s) left';
      statusIcon = Icons.error;
    } else if (daysLeft <= 30) {
      statusColor = AppTheme.warningAmber;
      statusText = '$daysLeft days left';
      statusIcon = Icons.warning_amber_rounded;
    } else {
      statusColor = AppTheme.primaryGreen;
      statusText = '$daysLeft days left';
      statusIcon = Icons.verified;
    }

    String expiryDisplay = '';
    if (expiresAt != null) {
      try {
        final dt = DateTime.parse(expiresAt);
        expiryDisplay = '${dt.day}/${dt.month}/${dt.year}';
      } catch (_) {
        expiryDisplay = expiresAt;
      }
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.vpn_key, size: 16, color: statusColor),
              const SizedBox(width: 6),
              Text('License',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: statusColor)),
              const Spacer(),
              Icon(statusIcon, size: 16, color: statusColor),
              const SizedBox(width: 4),
              Text(statusText,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: statusColor)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.business, size: 14, color: AppTheme.secondaryText(context)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(clientName,
                    style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
          if (expiryDisplay.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.event, size: 14, color: AppTheme.secondaryText(context)),
                const SizedBox(width: 6),
                Text('Expires: $expiryDisplay',
                    style: TextStyle(
                        fontSize: 12, color: AppTheme.secondaryText(context))),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                constraints: const BoxConstraints(maxWidth: 420),
                padding: const EdgeInsets.all(40),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Logo
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.local_pharmacy,
                          size: 48,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'RxLine',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryText(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Smart Pharmacy POS',
                        style: TextStyle(
                          color: AppTheme.secondaryText(context),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 32),

                      if (_error != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.dangerRed.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline,
                                  color: AppTheme.dangerRed, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: const TextStyle(
                                      color: AppTheme.dangerRed),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      TextFormField(
                        controller: _usernameController,
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Username is required' : null,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _passwordController,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        obscureText: true,
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Password is required' : null,
                        onFieldSubmitted: (_) => _login(),
                      ),
                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _login,
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Login',
                                  style: TextStyle(
                                      fontSize: 16, fontWeight: FontWeight.w600),
                                ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextButton.icon(
                        onPressed: () => _showAboutDialog(context),
                        icon: const Icon(Icons.info_outline, size: 18),
                        label: const Text('About'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
