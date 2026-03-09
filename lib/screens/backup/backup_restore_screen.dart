import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../database/db_helper.dart';
import '../../utils/app_theme.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  final _db = DatabaseHelper.instance;
  bool _processing = false;
  String _statusMessage = '';

  // Backup selection
  bool _backupProducts = true;
  bool _backupCategories = true;
  bool _backupTransactions = true;
  bool _backupRestocks = true;
  bool _backupReturns = true;
  bool _backupUsers = true;
  bool _backupSettings = true;
  bool _backupCustomers = true;

  // Restore selection — populated after picking a file
  Map<String, dynamic>? _restoreData;
  String? _restoreFileName;
  bool _restoreProducts = true;
  bool _restoreCategories = true;
  bool _restoreTransactions = true;
  bool _restoreRestocks = true;
  bool _restoreReturns = true;
  bool _restoreUsers = true;
  bool _restoreSettings = true;
  bool _restoreCustomers = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: ListView(
          children: [
            const Text('Backup & Restore',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),

            // ─── BACKUP SECTION ──────────────────────────
            _sectionHeader('Backup', Icons.backup, AppTheme.primaryGreen),
            const SizedBox(height: 8),
            Text(
              'Select the data you want to include in the backup file:',
              style: TextStyle(color: AppTheme.secondaryText(context), fontSize: 13),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  _backupCheckTile('Products / Stock', _backupProducts,
                      Icons.inventory_2, (v) => setState(() => _backupProducts = v!)),
                  _backupCheckTile('Categories', _backupCategories,
                      Icons.category, (v) => setState(() => _backupCategories = v!)),
                  _backupCheckTile('Transactions', _backupTransactions,
                      Icons.receipt_long, (v) => setState(() => _backupTransactions = v!)),
                  _backupCheckTile('Restocks', _backupRestocks,
                      Icons.move_to_inbox, (v) => setState(() => _backupRestocks = v!)),
                  _backupCheckTile('Returns', _backupReturns,
                      Icons.assignment_return, (v) => setState(() => _backupReturns = v!)),
                  _backupCheckTile('Users', _backupUsers,
                      Icons.people, (v) => setState(() => _backupUsers = v!)),
                  _backupCheckTile('Settings', _backupSettings,
                      Icons.settings, (v) => setState(() => _backupSettings = v!)),
                  _backupCheckTile('Customers', _backupCustomers,
                      Icons.person, (v) => setState(() => _backupCustomers = v!)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _selectAllButton(true),
                const SizedBox(width: 8),
                _selectAllButton(false),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _processing || !_hasAnyBackupSelected
                      ? null
                      : _performBackup,
                  icon: const Icon(Icons.save, size: 18),
                  label: const Text('Create Backup'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            // ─── RESTORE SECTION ─────────────────────────
            _sectionHeader('Restore', Icons.restore, AppTheme.accentBlue),
            const SizedBox(height: 8),
            Text(
              'Select a backup file, then choose which data to restore:',
              style: TextStyle(color: AppTheme.secondaryText(context), fontSize: 13),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _processing ? null : _pickRestoreFile,
              icon: const Icon(Icons.file_open, size: 18),
              label: Text(_restoreFileName ?? 'Select Backup File'),
            ),
            if (_restoreData != null) ...[
              const SizedBox(height: 12),
              _restoreInfo(),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    if (_restoreData!.containsKey('products'))
                      _backupCheckTile(
                          'Products / Stock (${(_restoreData!['products'] as List).length} items)',
                          _restoreProducts,
                          Icons.inventory_2,
                          (v) => setState(() => _restoreProducts = v!)),
                    if (_restoreData!.containsKey('categories'))
                      _backupCheckTile(
                          'Categories (${(_restoreData!['categories'] as List).length} items)',
                          _restoreCategories,
                          Icons.category,
                          (v) => setState(() => _restoreCategories = v!)),
                    if (_restoreData!.containsKey('transactions'))
                      _backupCheckTile(
                          'Transactions (${(_restoreData!['transactions'] as List).length} items)',
                          _restoreTransactions,
                          Icons.receipt_long,
                          (v) => setState(() => _restoreTransactions = v!)),
                    if (_restoreData!.containsKey('restocks'))
                      _backupCheckTile(
                          'Restocks (${(_restoreData!['restocks'] as List).length} items)',
                          _restoreRestocks,
                          Icons.move_to_inbox,
                          (v) => setState(() => _restoreRestocks = v!)),
                    if (_restoreData!.containsKey('returns'))
                      _backupCheckTile(
                          'Returns (${(_restoreData!['returns'] as List).length} items)',
                          _restoreReturns,
                          Icons.assignment_return,
                          (v) => setState(() => _restoreReturns = v!)),
                    if (_restoreData!.containsKey('users'))
                      _backupCheckTile(
                          'Users (${(_restoreData!['users'] as List).length} items)',
                          _restoreUsers,
                          Icons.people,
                          (v) => setState(() => _restoreUsers = v!)),
                    if (_restoreData!.containsKey('settings'))
                      _backupCheckTile(
                          'Settings (${(_restoreData!['settings'] as List).length} items)',
                          _restoreSettings,
                          Icons.settings,
                          (v) => setState(() => _restoreSettings = v!)),
                    if (_restoreData!.containsKey('customers'))
                      _backupCheckTile(
                          'Customers (${(_restoreData!['customers'] as List).length} items)',
                          _restoreCustomers,
                          Icons.person,
                          (v) => setState(() => _restoreCustomers = v!)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _processing || !_hasAnyRestoreSelected
                      ? null
                      : _confirmRestore,
                  icon: const Icon(Icons.restore, size: 18),
                  label: const Text('Restore Selected'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.accentBlue,
                  ),
                ),
              ),
            ],

            // Status message
            if (_statusMessage.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                color: _statusMessage.startsWith('Error')
                    ? AppTheme.accentRed.withValues(alpha: 0.1)
                    : AppTheme.primaryGreen.withValues(alpha: 0.1),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(
                        _statusMessage.startsWith('Error')
                            ? Icons.error_outline
                            : Icons.check_circle_outline,
                        color: _statusMessage.startsWith('Error')
                            ? AppTheme.accentRed
                            : AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_statusMessage,
                            style: TextStyle(
                              color: _statusMessage.startsWith('Error')
                                  ? AppTheme.accentRed
                                  : AppTheme.primaryGreen,
                              fontWeight: FontWeight.w500,
                            )),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (_processing)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ─── Helpers ──────────────────────────────────────────

  bool get _hasAnyBackupSelected =>
      _backupProducts ||
      _backupCategories ||
      _backupTransactions ||
      _backupRestocks ||
      _backupReturns ||
      _backupUsers ||
      _backupSettings ||
      _backupCustomers;

  bool get _hasAnyRestoreSelected {
    if (_restoreData == null) return false;
    if (_restoreData!.containsKey('products') && _restoreProducts) return true;
    if (_restoreData!.containsKey('categories') && _restoreCategories) return true;
    if (_restoreData!.containsKey('transactions') && _restoreTransactions) return true;
    if (_restoreData!.containsKey('restocks') && _restoreRestocks) return true;
    if (_restoreData!.containsKey('returns') && _restoreReturns) return true;
    if (_restoreData!.containsKey('users') && _restoreUsers) return true;
    if (_restoreData!.containsKey('settings') && _restoreSettings) return true;
    if (_restoreData!.containsKey('customers') && _restoreCustomers) return true;
    return false;
  }

  Widget _sectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 10),
        Text(title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _backupCheckTile(
      String label, bool value, IconData icon, ValueChanged<bool?> onChanged) {
    return CheckboxListTile(
      value: value,
      onChanged: onChanged,
      title: Text(label, style: const TextStyle(fontSize: 14)),
      secondary: Icon(icon, size: 20, color: AppTheme.primaryGreen),
      dense: true,
      controlAffinity: ListTileControlAffinity.leading,
    );
  }

  Widget _selectAllButton(bool selectAll) {
    return TextButton(
      onPressed: () {
        setState(() {
          _backupProducts = selectAll;
          _backupCategories = selectAll;
          _backupTransactions = selectAll;
          _backupRestocks = selectAll;
          _backupReturns = selectAll;
          _backupUsers = selectAll;
          _backupSettings = selectAll;
          _backupCustomers = selectAll;
        });
      },
      child: Text(selectAll ? 'Select All' : 'Deselect All',
          style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _restoreInfo() {
    final meta = _restoreData!['meta'] as Map<String, dynamic>?;
    if (meta == null) return const SizedBox();
    return Card(
      color: AppTheme.accentBlue.withValues(alpha: 0.06),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Backup from: ${meta['date'] ?? 'Unknown'}',
                style: const TextStyle(fontSize: 13)),
            Text('App: ${meta['app'] ?? ''} v${meta['version'] ?? ''}',
                style:
                    TextStyle(fontSize: 12, color: AppTheme.secondaryText(context))),
          ],
        ),
      ),
    );
  }

  // ─── Backup Logic ─────────────────────────────────────

  Future<void> _performBackup() async {
    setState(() {
      _processing = true;
      _statusMessage = '';
    });

    try {
      final db = await _db.database;
      final backup = <String, dynamic>{};

      // Meta info
      backup['meta'] = {
        'app': 'RxLine',
        'version': '1.0.0-alpha.1',
        'date': DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now()),
      };

      if (_backupProducts) {
        final rows = await db.query('products');
        backup['products'] = rows;
      }
      if (_backupCategories) {
        final rows = await db.query('categories');
        backup['categories'] = rows;
      }
      if (_backupTransactions) {
        final rows = await db.query('transactions');
        backup['transactions'] = rows;
      }
      if (_backupRestocks) {
        final rows = await db.query('restocks');
        backup['restocks'] = rows;
      }
      if (_backupReturns) {
        final rows = await db.query('returns');
        backup['returns'] = rows;
      }
      if (_backupUsers) {
        final rows = await db.query('users');
        backup['users'] = rows;
      }
      if (_backupSettings) {
        final rows = await db.query('settings');
        backup['settings'] = rows;
      }
      if (_backupCustomers) {
        final rows = await db.query('customers');
        backup['customers'] = rows;
      }

      final jsonString = const JsonEncoder.withIndent('  ').convert(backup);
      final bytes = Uint8List.fromList(utf8.encode(jsonString));
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'rxline_backup_$timestamp.json';

      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save backup file',
        fileName: fileName,
        bytes: bytes,
      );

      if (savedPath == null) {
        setState(() => _processing = false);
        return;
      }

      // On platforms where bytes param isn't supported, write file manually
      final file = File(savedPath);
      if (!await file.exists() || await file.length() == 0) {
        await file.writeAsBytes(bytes);
      }

      setState(() {
        _statusMessage = 'Backup saved successfully';
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'Error: $e';
      });
    } finally {
      setState(() => _processing = false);
    }
  }

  // ─── Restore Logic ────────────────────────────────────

  Future<void> _pickRestoreFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
        dialogTitle: 'Select RxLine Backup File',
      );
      if (result == null || result.files.isEmpty) return;

      String content;
      final fileBytes = result.files.single.bytes;
      if (fileBytes != null) {
        content = utf8.decode(fileBytes);
      } else {
        final filePath = result.files.single.path;
        if (filePath == null) return;
        content = await File(filePath).readAsString();
      }
      final data = jsonDecode(content) as Map<String, dynamic>;

      setState(() {
        _restoreData = data;
        _restoreFileName = result.files.single.name;
        // Auto-select only sections that exist in the backup
        _restoreProducts = data.containsKey('products');
        _restoreCategories = data.containsKey('categories');
        _restoreTransactions = data.containsKey('transactions');
        _restoreRestocks = data.containsKey('restocks');
        _restoreReturns = data.containsKey('returns');
        _restoreUsers = data.containsKey('users');
        _restoreSettings = data.containsKey('settings');
        _restoreCustomers = data.containsKey('customers');
        _statusMessage = '';
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'Error reading file: $e';
        _restoreData = null;
        _restoreFileName = null;
      });
    }
  }

  Future<void> _confirmRestore() async {
    final sections = <String>[];
    if (_restoreProducts) sections.add('Products');
    if (_restoreCategories) sections.add('Categories');
    if (_restoreTransactions) sections.add('Transactions');
    if (_restoreRestocks) sections.add('Restocks');
    if (_restoreReturns) sections.add('Returns');
    if (_restoreUsers) sections.add('Users');
    if (_restoreSettings) sections.add('Settings');
    if (_restoreCustomers) sections.add('Customers');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Restore'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This will replace the selected data with the backup data. '
              'This action cannot be undone.',
              style: TextStyle(color: AppTheme.accentRed),
            ),
            const SizedBox(height: 12),
            const Text('Data to restore:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            ...sections.map((s) => Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text('• $s', style: const TextStyle(fontSize: 13)),
                )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.accentRed),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _performRestore();
    }
  }

  Future<void> _performRestore() async {
    setState(() {
      _processing = true;
      _statusMessage = '';
    });

    try {
      final db = await _db.database;
      final data = _restoreData!;
      int restoredCount = 0;

      await db.transaction((txn) async {
        if (_restoreProducts && data.containsKey('products')) {
          await txn.delete('products');
          final products = data['products'] as List;
          for (final row in products) {
            await txn.insert('products', Map<String, dynamic>.from(row));
          }
          restoredCount += products.length;
        }

        if (_restoreCategories && data.containsKey('categories')) {
          await txn.delete('categories');
          final categories = data['categories'] as List;
          for (final row in categories) {
            await txn.insert('categories', Map<String, dynamic>.from(row));
          }
          restoredCount += categories.length;
        }

        if (_restoreTransactions && data.containsKey('transactions')) {
          await txn.delete('transactions');
          final transactions = data['transactions'] as List;
          for (final row in transactions) {
            await txn.insert('transactions', Map<String, dynamic>.from(row));
          }
          restoredCount += transactions.length;
        }

        if (_restoreRestocks && data.containsKey('restocks')) {
          await txn.delete('restocks');
          final restocks = data['restocks'] as List;
          for (final row in restocks) {
            await txn.insert('restocks', Map<String, dynamic>.from(row));
          }
          restoredCount += restocks.length;
        }

        if (_restoreReturns && data.containsKey('returns')) {
          await txn.delete('returns');
          final returns = data['returns'] as List;
          for (final row in returns) {
            await txn.insert('returns', Map<String, dynamic>.from(row));
          }
          restoredCount += returns.length;
        }

        if (_restoreUsers && data.containsKey('users')) {
          await txn.delete('users');
          final users = data['users'] as List;
          for (final row in users) {
            await txn.insert('users', Map<String, dynamic>.from(row));
          }
          restoredCount += users.length;
        }

        if (_restoreSettings && data.containsKey('settings')) {
          await txn.delete('settings');
          final settings = data['settings'] as List;
          for (final row in settings) {
            await txn.insert('settings', Map<String, dynamic>.from(row));
          }
          restoredCount += settings.length;
        }

        if (_restoreCustomers && data.containsKey('customers')) {
          await txn.delete('customers');
          final customers = data['customers'] as List;
          for (final row in customers) {
            await txn.insert('customers', Map<String, dynamic>.from(row));
          }
          restoredCount += customers.length;
        }
      });

      setState(() {
        _statusMessage = 'Restore complete — $restoredCount records restored';
        _restoreData = null;
        _restoreFileName = null;
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'Error: $e';
      });
    } finally {
      setState(() => _processing = false);
    }
  }
}
