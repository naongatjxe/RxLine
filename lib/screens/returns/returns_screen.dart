import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../database/db_helper.dart';
import '../../models/product.dart';
import '../../models/product_return.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/helpers.dart';

class ReturnsScreen extends StatefulWidget {
  const ReturnsScreen({super.key});

  @override
  State<ReturnsScreen> createState() => _ReturnsScreenState();
}

class _ReturnsScreenState extends State<ReturnsScreen> {
  final _db = DatabaseHelper.instance;
  List<ProductReturn> _returns = [];
  bool _loading = true;

  static const _reasons = [
    'Expired',
    'Damaged',
    'Defective',
    'Wrong Product',
    'Customer Return',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final returns = await _db.getReturns();
    setState(() {
      _returns = returns;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Returns',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                FilledButton.icon(
                  onPressed: () => _showReturnDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Return'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _returns.isEmpty
                      ? Center(
                          child: Text('No return records',
                              style: TextStyle(color: AppTheme.secondaryText(context))))
                      : Card(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: SingleChildScrollView(
                              child: DataTable(
                              headingRowColor: WidgetStateProperty.all(
                                  AppTheme.primaryGreen.withValues(alpha: 0.1)),
                              columns: const [
                                DataColumn(label: Text('Product')),
                                DataColumn(label: Text('Quantity')),
                                DataColumn(label: Text('Reason')),
                                DataColumn(label: Text('Added By')),
                                DataColumn(label: Text('Date')),
                              ],
                              rows: _returns.map((r) {
                                return DataRow(cells: [
                                  DataCell(Text(r.productName)),
                                  DataCell(Text('${r.quantity}')),
                                  DataCell(_reasonChip(r.reason)),
                                  DataCell(Text(r.addedBy)),
                                  DataCell(Text(formatDateTime(r.date))),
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

  Widget _reasonChip(String reason) {
    Color bg;
    switch (reason) {
      case 'Expired':
        bg = AppTheme.accentRed;
        break;
      case 'Damaged':
        bg = AppTheme.accentAmber;
        break;
      case 'Defective':
        bg = Colors.orange;
        break;
      case 'Customer Return':
        bg = AppTheme.accentBlue;
        break;
      default:
        bg = AppTheme.bodyText;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child:
          Text(reason, style: const TextStyle(color: Colors.white, fontSize: 11)),
    );
  }

  Future<void> _showReturnDialog() async {
    Product? selectedProduct;
    final qtyCtrl = TextEditingController(text: '1');
    String selectedReason = _reasons.first;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Return Product'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
              children: [
                Autocomplete<Product>(
                  displayStringForOption: (p) =>
                      '${p.name} (Qty: ${p.quantity})',
                  optionsBuilder: (textEditingValue) async {
                    if (textEditingValue.text.isEmpty) {
                      return const Iterable<Product>.empty();
                    }
                    return await _db.searchProducts(
                      search: textEditingValue.text,
                      limit: 20,
                    );
                  },
                  onSelected: (v) =>
                      setDialogState(() => selectedProduct = v),
                  fieldViewBuilder: (ctx, controller, focusNode, onSubmit) {
                    return TextField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        labelText: 'Search Product',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.search, size: 20),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Quantity', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedReason,
                  decoration: const InputDecoration(
                      labelText: 'Reason', border: OutlineInputBorder()),
                  items: _reasons
                      .map((r) =>
                          DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) =>
                      setDialogState(() => selectedReason = v ?? _reasons.first),
                ),
              ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (selectedProduct == null) return;
                final qty = int.tryParse(qtyCtrl.text) ?? 0;
                if (qty <= 0) return;

                final userName = Provider.of<AuthProvider>(ctx, listen: false)
                        .currentUser
                        ?.fullname ??
                    '';

                final ret = ProductReturn(
                  productId: selectedProduct!.id!,
                  productName: selectedProduct!.name,
                  quantity: qty,
                  reason: selectedReason,
                  addedBy: userName,
                );
                await _db.insertReturn(ret);
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              },
              child: const Text('Submit Return'),
            ),
          ],
        ),
      ),
    );
  }
}
