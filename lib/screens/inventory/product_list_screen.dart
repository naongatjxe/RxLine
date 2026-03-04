import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../database/db_helper.dart';
import '../../models/product.dart';
import '../../models/category.dart';
import '../../providers/settings_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/helpers.dart';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final _db = DatabaseHelper.instance;
  final ScrollController _scrollController = ScrollController();

  static const int _pageSize = 50;

  List<Product> _products = [];
  List<Category> _categories = [];
  String _searchQuery = '';
  String _selectedCategory = 'All';
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _offset = 0;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    final categories = await _db.getCategories();
    if (mounted) {
      setState(() {
        _categories = categories;
        _loading = false;
      });
    }
    _resetAndLoad();
  }

  Future<void> _resetAndLoad() async {
    _offset = 0;
    _hasMore = true;
    _products = [];
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);

    final results = await _db.searchProducts(
      search: _searchQuery,
      category: _selectedCategory,
      limit: _pageSize,
      offset: _offset,
    );

    if (mounted) {
      setState(() {
        _products.addAll(results);
        _offset += results.length;
        _hasMore = results.length == _pageSize;
        _loadingMore = false;
      });
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  void _onSearchChanged(String v) {
    _searchQuery = v;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _resetAndLoad();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.dispose();
    super.dispose();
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
            // Header row
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Products',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                SizedBox(
                  width: 200,
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 10),
                    ),
                    onChanged: _onSearchChanged,
                  ),
                ),
                DropdownButton<String>(
                  value: _selectedCategory,
                  isDense: true,
                  items: [
                    const DropdownMenuItem(
                        value: 'All', child: Text('All')),
                    ..._categories.map((c) => DropdownMenuItem(
                        value: c.name, child: Text(c.name))),
                  ],
                  onChanged: (v) {
                    setState(() => _selectedCategory = v ?? 'All');
                    _resetAndLoad();
                  },
                ),
                FilledButton.icon(
                  onPressed: () => _showProductDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Product list (virtualized)
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _products.isEmpty && !_loadingMore
                      ? Center(
                          child: Text('No products found',
                              style: TextStyle(color: AppTheme.secondaryText(context))))
                      : Card(
                          child: Column(
                            children: [
                              // Table header
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                color: AppTheme.primaryGreen
                                    .withValues(alpha: 0.1),
                                child: const Row(
                                  children: [
                                    Expanded(
                                        flex: 3,
                                        child: Text('Name',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12))),
                                    Expanded(
                                        flex: 2,
                                        child: Text('Category',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12))),
                                    SizedBox(
                                        width: 70,
                                        child: Text('Price',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12),
                                            textAlign: TextAlign.right)),
                                    SizedBox(
                                        width: 50,
                                        child: Text('Qty',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12),
                                            textAlign: TextAlign.center)),
                                    SizedBox(
                                        width: 80,
                                        child: Text('Status',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12),
                                            textAlign: TextAlign.center)),
                                    SizedBox(width: 56),
                                  ],
                                ),
                              ),
                              // Product rows
                              Expanded(
                                child: ListView.builder(
                                  controller: _scrollController,
                                  itemCount:
                                      _products.length + (_hasMore ? 1 : 0),
                                  itemBuilder: (ctx, i) {
                                    if (i >= _products.length) {
                                      return const Padding(
                                        padding: EdgeInsets.all(16),
                                        child: Center(
                                            child:
                                                CircularProgressIndicator(
                                                    strokeWidth: 2)),
                                      );
                                    }
                                    final p = _products[i];
                                    final status = stockStatus(
                                        p.quantity, p.minStock, p.stock);
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: i % 2 == 0
                                            ? AppTheme.surfaceColor(context)
                                            : AppTheme.stripe(context),
                                        border: Border(
                                          bottom: BorderSide(
                                              color: AppTheme.border(context),
                                              width: 0.5),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            flex: 3,
                                            child: Text(p.name,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight:
                                                        FontWeight.w500)),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Text(p.category,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontSize: 12,
                                                    color:
                                                        AppTheme.secondaryText(context))),
                                          ),
                                          SizedBox(
                                            width: 70,
                                            child: Text(
                                                '$currency${moneyFormat(p.price)}',
                                                textAlign: TextAlign.right,
                                                style: const TextStyle(
                                                    fontSize: 12)),
                                          ),
                                          SizedBox(
                                            width: 50,
                                            child: Text('${p.quantity}',
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                    fontSize: 12)),
                                          ),
                                          SizedBox(
                                            width: 80,
                                            child: _statusChip(status),
                                          ),
                                          SizedBox(
                                            width: 56,
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                SizedBox(
                                                  width: 24,
                                                  height: 24,
                                                  child: IconButton(
                                                    icon: const Icon(
                                                        Icons.edit,
                                                        size: 16,
                                                        color: AppTheme
                                                            .accentBlue),
                                                    onPressed: () =>
                                                        _showProductDialog(
                                                            product: p),
                                                    padding: EdgeInsets.zero,
                                                    constraints:
                                                        const BoxConstraints(),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                SizedBox(
                                                  width: 24,
                                                  height: 24,
                                                  child: IconButton(
                                                    icon: const Icon(
                                                        Icons.delete,
                                                        size: 16,
                                                        color: AppTheme
                                                            .accentRed),
                                                    onPressed: () =>
                                                        _deleteProduct(p),
                                                    padding: EdgeInsets.zero,
                                                    constraints:
                                                        const BoxConstraints(),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String status) {
    Color bg;
    switch (status) {
      case 'In Stock':
        bg = AppTheme.primaryGreen;
        break;
      case 'Low Stock':
        bg = AppTheme.accentAmber;
        break;
      case 'Out of Stock':
        bg = AppTheme.accentRed;
        break;
      default:
        bg = AppTheme.bodyText;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Text(status,
          style: const TextStyle(color: Colors.white, fontSize: 11)),
    );
  }

  Future<void> _deleteProduct(Product p) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Delete "${p.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: AppTheme.accentRed),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true) {
      await _db.deleteProduct(p.id!);
      _resetAndLoad();
    }
  }

  Future<void> _showProductDialog({Product? product}) async {
    final isEdit = product != null;
    final isAdmin = Provider.of<AuthProvider>(context, listen: false).currentUser?.isAdmin ?? false;
    final lockPriceQty = isEdit && !isAdmin;
    final nameCtrl = TextEditingController(text: product?.name ?? '');
    final barcodeCtrl =
        TextEditingController(text: product?.barcode.toString() ?? '');
    final priceCtrl =
        TextEditingController(text: product?.price.toString() ?? '');
    final qtyCtrl =
        TextEditingController(text: product?.quantity.toString() ?? '0');
    final minStockCtrl =
        TextEditingController(text: product?.minStock.toString() ?? '1');
    // Store ISO date for DB, display formatted date in text field
    String isoExpiryDate = product?.expirationDate ?? '';
    final expiryCtrl =
        TextEditingController(text: formatDate(isoExpiryDate).isNotEmpty ? formatDate(isoExpiryDate) : isoExpiryDate);
    String selectedCategory = product?.category ?? '';
    int stockEnabled = product?.stock ?? 1;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Edit Product' : 'Add Product'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Product Name', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: barcodeCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Barcode',
                              border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedCategory.isEmpty
                              ? null
                              : selectedCategory,
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: 'Category',
                              border: OutlineInputBorder()),
                          items: _categories
                              .map((c) => DropdownMenuItem(
                                  value: c.name,
                                  child: Text(c.name,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) =>
                              setDialogState(() => selectedCategory = v ?? ''),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          readOnly: lockPriceQty,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                              labelText: 'Price',
                              border: const OutlineInputBorder(),
                              filled: lockPriceQty,
                              fillColor: lockPriceQty ? Theme.of(context).disabledColor.withValues(alpha: 0.1) : null,
                              suffixIcon: lockPriceQty ? const Icon(Icons.lock_outline, size: 16) : null),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          readOnly: lockPriceQty,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                              labelText: 'Quantity',
                              border: const OutlineInputBorder(),
                              filled: lockPriceQty,
                              fillColor: lockPriceQty ? Theme.of(context).disabledColor.withValues(alpha: 0.1) : null,
                              suffixIcon: lockPriceQty ? const Icon(Icons.lock_outline, size: 16) : null),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: minStockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Min Stock Alert',
                              border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: expiryCtrl,
                          readOnly: true,
                          decoration: InputDecoration(
                            labelText: 'Expiration Date',
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.calendar_today),
                              onPressed: () async {
                                final date = await showDatePicker(
                                  context: ctx,
                                  initialDate: DateTime.now(),
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime(2100),
                                );
                                if (date != null) {
                                  isoExpiryDate = date.toIso8601String().split('T').first;
                                  expiryCtrl.text = formatDate(isoExpiryDate);
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Enable Stock Check'),
                    value: stockEnabled == 1,
                    onChanged: (v) =>
                        setDialogState(() => stockEnabled = v ? 1 : 0),
                    contentPadding: EdgeInsets.zero,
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
                if (nameCtrl.text.isEmpty) return;
                final p = Product(
                  id: product?.id,
                  name: nameCtrl.text.trim(),
                  barcode: int.tryParse(barcodeCtrl.text) ?? 0,
                  category: selectedCategory,
                  price: double.tryParse(priceCtrl.text) ?? 0,
                  quantity: int.tryParse(qtyCtrl.text) ?? 0,
                  minStock: int.tryParse(minStockCtrl.text) ?? 1,
                  stock: stockEnabled,
                  expirationDate: isoExpiryDate,
                );
                if (isEdit) {
                  await _db.updateProduct(p);
                } else {
                  await _db.insertProduct(p);
                }
                if (ctx.mounted) Navigator.pop(ctx);
                _resetAndLoad();
              },
              child: Text(isEdit ? 'Update' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }
}

String stockStatus(int qty, int minStock, int stockCheck) {
  if (stockCheck == 0) return 'N/A';
  if (qty <= 0) return 'Out of Stock';
  if (qty <= minStock) return 'Low Stock';
  return 'In Stock';
}
