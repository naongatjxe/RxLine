import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../database/db_helper.dart';
import '../../models/transaction.dart' as models;
import '../../providers/settings_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/receipt_dialog.dart';

class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({super.key});

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  final _db = DatabaseHelper.instance;
  List<models.Transaction> _transactions = [];
  bool _loading = true;

  late DateTime? _startDate;
  late DateTime? _endDate;
  int _statusFilter = -1; // -1 = all, 0 = hold, 1 = paid

  double _totalSales = 0;
  double _totalCash = 0;
  double _totalCard = 0;
  int _totalOrders = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, now.day);
    _endDate = DateTime(now.year, now.month, now.day);
    _load();
  }

  bool _isToday(DateTime start, DateTime end) {
    final now = DateTime.now();
    return start.year == now.year &&
        start.month == now.month &&
        start.day == now.day &&
        end.year == now.year &&
        end.month == now.month &&
        end.day == now.day;
  }

  Future<void> _load() async {
    final txns = await _db.getTransactions(
      startDate: _startDate,
      endDate: _endDate,
      status: _statusFilter >= 0 ? _statusFilter : null,
    );
    double sales = 0, cash = 0, card = 0;
    for (final t in txns) {
      if (t.status == 1) {
        sales += t.total;
        if (t.paymentType == 'Cash') cash += t.total;
        if (t.paymentType == 'Card') card += t.total;
      }
    }
    setState(() {
      _transactions = txns;
      _totalSales = sales;
      _totalCash = cash;
      _totalCard = card;
      _totalOrders = txns.where((t) => t.status == 1).length;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currency =
        Provider.of<SettingsProvider>(context).settings.currencySymbol;

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                _startDate != null && _endDate != null && _isToday(_startDate!, _endDate!)
                    ? 'Today\'s Transactions'
                    : 'Transactions',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),

            // Summary Cards - scrollable horizontally on small screens
            SizedBox(
              height: 72,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _summaryCard('Sales', '$currency ${moneyFormat(_totalSales)}',
                      Icons.attach_money, AppTheme.primaryGreen),
                  const SizedBox(width: 8),
                  _summaryCard('Orders', '$_totalOrders', Icons.receipt,
                      AppTheme.accentBlue),
                  const SizedBox(width: 8),
                  _summaryCard('Cash', '$currency ${moneyFormat(_totalCash)}',
                      Icons.payments, AppTheme.accentTeal),
                  const SizedBox(width: 8),
                  _summaryCard('Card', '$currency ${moneyFormat(_totalCard)}',
                      Icons.credit_card, AppTheme.accentCyan),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Filters
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
              children: [
                // Date range
                OutlinedButton.icon(
                  onPressed: _pickDateRange,
                  icon: const Icon(Icons.date_range, size: 18),
                  label: Text(_startDate != null && _endDate != null
                      ? _isToday(_startDate!, _endDate!)
                          ? 'Today'
                          : '${formatDate(_startDate!.toIso8601String())} - ${formatDate(_endDate!.toIso8601String())}'
                      : 'All Dates'),
                ),
                if (_startDate != null && !_isToday(_startDate!, _endDate!)) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    tooltip: 'Reset to Today',
                    onPressed: () {
                      final now = DateTime.now();
                      _startDate = DateTime(now.year, now.month, now.day);
                      _endDate = DateTime(now.year, now.month, now.day);
                      _load();
                    },
                  ),
                ],
                const SizedBox(width: 12),
                // Status filter
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: -1, label: Text('All')),
                    ButtonSegment(value: 1, label: Text('Paid')),
                    ButtonSegment(value: 0, label: Text('Hold')),
                  ],
                  selected: {_statusFilter},
                  onSelectionChanged: (vals) {
                    setState(() => _statusFilter = vals.first);
                    _load();
                  },
                ),
                const SizedBox(width: 12),
                // Export CSV
                FilledButton.icon(
                  onPressed: _transactions.isEmpty ? null : _exportCsv,
                  icon: const Icon(Icons.download, size: 18),
                  label: const Text('Export CSV'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.accentTeal,
                  ),
                ),
              ],
              ),
            ),
            const SizedBox(height: 12),

            // Transaction table
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _transactions.isEmpty
                      ? Center(
                          child: Text('No transactions found',
                              style: TextStyle(color: AppTheme.secondaryText(context))))
                      : Card(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: SingleChildScrollView(
                              child: DataTable(
                              headingRowColor: WidgetStateProperty.all(
                                  AppTheme.primaryGreen.withValues(alpha: 0.1)),
                              columns: const [
                                DataColumn(label: Text('Order #')),
                                DataColumn(label: Text('Date')),
                                DataColumn(label: Text('Items')),
                                DataColumn(label: Text('Total')),
                                DataColumn(label: Text('Payment')),
                                DataColumn(label: Text('Status')),
                                DataColumn(label: Text('Actions')),
                              ],
                              rows: _transactions.map((t) {
                                return DataRow(cells: [
                                  DataCell(Text('#${t.orderId}')),
                                  DataCell(Text(formatDateTime(t.date))),
                                  DataCell(Text(
                                      '${t.cartItems.length} item(s)')),
                                  DataCell(Text(
                                      '$currency ${moneyFormat(t.total)}')),
                                  DataCell(Text(t.paymentType.isEmpty
                                      ? '-'
                                      : t.paymentType)),
                                  DataCell(_statusChip(t.status)),
                                  DataCell(Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.visibility,
                                            size: 20,
                                            color: AppTheme.accentBlue),
                                        tooltip: 'View Receipt',
                                        onPressed: () => _viewReceipt(t),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete,
                                            size: 20,
                                            color: AppTheme.accentRed),
                                        onPressed: () => _deleteTransaction(t),
                                      ),
                                    ],
                                  )),
                                ]);
                              }).toList(),
                              ),
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(String title, String value, IconData icon, Color color) {
    return SizedBox(
      width: 170,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: color.withValues(alpha: 0.15),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title,
                        style: TextStyle(
                            fontSize: 11, color: AppTheme.secondaryText(context))),
                    Text(value,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip(int status) {
    final isPaid = status == 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isPaid ? AppTheme.primaryGreen : AppTheme.accentAmber,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(isPaid ? 'Paid' : 'Hold',
          style: const TextStyle(color: Colors.white, fontSize: 11)),
    );
  }

  Future<void> _pickDateRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
    );
    if (range != null) {
      _startDate = range.start;
      _endDate = range.end;
      _load();
    }
  }

  void _viewReceipt(models.Transaction t) {
    showDialog(
      context: context,
      builder: (_) => ReceiptDialog(transaction: t),
    );
  }

  Future<void> _exportCsv() async {
    final currency =
        Provider.of<SettingsProvider>(context, listen: false).settings.currencySymbol;

    // Build CSV content
    final buf = StringBuffer();
    buf.writeln('Order #,Date,Items,Total,Payment,Status');

    double grandTotal = 0;
    double cashTotal = 0;
    double cardTotal = 0;
    int paidCount = 0;

    for (final t in _transactions) {
      final status = t.status == 1 ? 'Paid' : 'Hold';
      final payment = t.paymentType.isEmpty ? '-' : t.paymentType;
      buf.writeln(
          '#${t.orderId},${formatDateTime(t.date)},${t.cartItems.length},$currency ${moneyFormat(t.total)},$payment,$status');

      if (t.status == 1) {
        grandTotal += t.total;
        paidCount++;
        if (t.paymentType == 'Cash') cashTotal += t.total;
        if (t.paymentType == 'Card') cardTotal += t.total;
      }
    }

    // Summary rows
    buf.writeln();
    buf.writeln('PERIOD SUMMARY');
    if (_startDate != null && _endDate != null) {
      buf.writeln('Period,${formatDate(_startDate!.toIso8601String())} - ${formatDate(_endDate!.toIso8601String())}');
    }
    buf.writeln('Total Transactions,${_transactions.length}');
    buf.writeln('Paid Orders,$paidCount');
    buf.writeln('Total Sales,$currency ${moneyFormat(grandTotal)}');
    buf.writeln('Cash Total,$currency ${moneyFormat(cashTotal)}');
    buf.writeln('Card Total,$currency ${moneyFormat(cardTotal)}');

    // Let user pick a folder to save the CSV
    try {
      final selectedDir = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Select folder to save CSV',
      );
      if (selectedDir == null) return; // user cancelled

      final dateStr = _startDate != null && _endDate != null
          ? '${_startDate!.year}${_startDate!.month.toString().padLeft(2, '0')}${_startDate!.day.toString().padLeft(2, '0')}-${_endDate!.year}${_endDate!.month.toString().padLeft(2, '0')}${_endDate!.day.toString().padLeft(2, '0')}'
          : 'all';
      final fileName = 'rxline_transactions_$dateStr.csv';
      final file = File('$selectedDir/$fileName');
      await file.writeAsString(buf.toString());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved to $selectedDir/$fileName'),
            backgroundColor: AppTheme.primaryGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _deleteTransaction(models.Transaction t) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: Text('Delete order #${t.orderId}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style:
                  FilledButton.styleFrom(backgroundColor: AppTheme.accentRed),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true) {
      await _db.deleteTransaction(t.id!);
      _load();
    }
  }
}
