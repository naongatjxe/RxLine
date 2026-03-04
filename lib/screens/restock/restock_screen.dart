import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../database/db_helper.dart';
import '../../models/product.dart';
import '../../models/restock.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/helpers.dart';

class RestockScreen extends StatefulWidget {
  const RestockScreen({super.key});

  @override
  State<RestockScreen> createState() => _RestockScreenState();
}

class _RestockScreenState extends State<RestockScreen> {
  final _db = DatabaseHelper.instance;
  List<Restock> _restocks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final restocks = await _db.getRestocks();
    setState(() {
      _restocks = restocks;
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
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Restock',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                FilledButton.icon(
                  onPressed: () => _showRestockDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Restock'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _restocks.isEmpty
                      ? Center(
                          child: Text('No restock records',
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
                                DataColumn(label: Text('Supplier')),
                                DataColumn(label: Text('Cost')),
                                DataColumn(label: Text('Added By')),
                                DataColumn(label: Text('Date')),
                              ],
                              rows: _restocks.map((r) {
                                return DataRow(cells: [
                                  DataCell(Text(r.productName)),
                                  DataCell(Text('${r.quantity}')),
                                  DataCell(Text(r.supplier)),
                                  DataCell(Text(
                                      '$currency${moneyFormat(r.cost)}')),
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

  Future<void> _showRestockDialog() async {
    Product? selectedProduct;
    final qtyCtrl = TextEditingController(text: '1');
    final supplierCtrl = TextEditingController();
    final costCtrl = TextEditingController(text: '0');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Restock Product'),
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
                      labelText: 'Quantity to Add',
                      border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: supplierCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Supplier', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: costCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Cost', border: OutlineInputBorder()),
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

                final restock = Restock(
                  productId: selectedProduct!.id!,
                  productName: selectedProduct!.name,
                  quantity: qty,
                  supplier: supplierCtrl.text.trim(),
                  cost: double.tryParse(costCtrl.text) ?? 0,
                  addedBy: userName,
                );
                await _db.insertRestock(restock);
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              },
              child: const Text('Restock'),
            ),
          ],
        ),
      ),
    );
  }
}
