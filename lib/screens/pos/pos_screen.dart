import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../database/db_helper.dart';
import '../../models/product.dart';
import '../../models/category.dart' as cat;
import '../../models/transaction.dart';
import '../../providers/cart_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/payment_dialog.dart';
import '../../widgets/hold_order_dialog.dart';
import '../../widgets/receipt_dialog.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final DatabaseHelper _db = DatabaseHelper();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  final ScrollController _productScrollController = ScrollController();

  static const int _pageSize = 50;

  List<Product> _products = [];
  List<cat.Category> _categories = [];
  List<Transaction> _holdOrders = [];
  String _selectedCategory = 'All';
  bool _isLoading = false;
  bool _hasMore = true;
  int _offset = 0;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _productScrollController.addListener(_onScroll);
    _loadInitialData();
  }

  /// Load categories, hold orders, and first page of products.
  Future<void> _loadInitialData() async {
    final categories = await _db.getCategories();
    final holdOrders = await _db.getHoldOrders();

    if (mounted) {
      setState(() {
        _categories = categories;
        _holdOrders = holdOrders;
      });
    }
    _resetAndLoadProducts();
  }

  /// Reload only hold orders (lightweight, after hold/payment).
  Future<void> _reloadHoldOrders() async {
    final holdOrders = await _db.getHoldOrders();
    if (mounted) setState(() => _holdOrders = holdOrders);
  }

  /// Reset product list and load first page from DB with current filters.
  Future<void> _resetAndLoadProducts() async {
    _offset = 0;
    _hasMore = true;
    _products = [];
    await _loadMoreProducts();
  }

  /// Load next page of products from database.
  Future<void> _loadMoreProducts() async {
    if (_isLoading || !_hasMore) return;
    _isLoading = true;

    final results = await _db.searchProducts(
      search: _searchController.text.trim(),
      category: _selectedCategory,
      limit: _pageSize,
      offset: _offset,
    );

    if (mounted) {
      setState(() {
        _products.addAll(results);
        _offset += results.length;
        _hasMore = results.length == _pageSize;
        _isLoading = false;
      });
    }
  }

  /// Triggered when user scrolls near the bottom.
  void _onScroll() {
    if (_productScrollController.position.pixels >=
        _productScrollController.position.maxScrollExtent - 200) {
      _loadMoreProducts();
    }
  }

  /// Debounced search — waits 300ms after last keystroke before querying DB.
  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _resetAndLoadProducts();
    });
  }

  /// Category changed — immediately reload from DB.
  void _onCategoryChanged(String? val) {
    setState(() => _selectedCategory = val ?? 'All');
    _resetAndLoadProducts();
  }

  void _addToCart(Product product) {
    if (product.isExpired) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.name} is expired! Please restock.'),
          backgroundColor: AppTheme.dangerRed,
        ),
      );
      return;
    }

    if (product.stock == 1 && product.quantity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.name} is out of stock!'),
          backgroundColor: AppTheme.dangerRed,
        ),
      );
      return;
    }

    final cart = Provider.of<CartProvider>(context, listen: false);
    cart.addItem(product);
    // Trigger rebuild so qty badge updates (cart qty is checked in _buildProductCard)
    setState(() {});
  }

  void _showPaymentDialog() {
    final cart = Provider.of<CartProvider>(context, listen: false);
    if (cart.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Cart is empty'), backgroundColor: AppTheme.warningAmber),
      );
      return;
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobileCart = screenWidth < 700;
    // Close mobile cart bottom sheet before showing payment dialog
    if (isMobileCart) Navigator.pop(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PaymentDialog(
        onPaymentComplete: (transaction) {
          _resetAndLoadProducts(); // refresh quantities
          _reloadHoldOrders();
          _showReceipt(transaction);
        },
      ),
    );
  }

  void _showHoldDialog() {
    final cart = Provider.of<CartProvider>(context, listen: false);
    if (cart.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Cart is empty'), backgroundColor: AppTheme.warningAmber),
      );
      return;
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobileCart = screenWidth < 700;
    // Close mobile cart bottom sheet before showing hold dialog
    if (isMobileCart) Navigator.pop(context);

    showDialog(
      context: context,
      builder: (ctx) => HoldOrderDialog(
        onHoldComplete: () {
          _reloadHoldOrders();
        },
      ),
    );
  }

  void _showReceipt(Transaction transaction) {
    showDialog(
      context: context,
      builder: (ctx) => ReceiptDialog(transaction: transaction),
    );
  }

  void _loadHoldOrder(Transaction order) {
    final cart = Provider.of<CartProvider>(context, listen: false);
    cart.loadFromTransaction(order);
    _reloadHoldOrders();
  }

  void _showMobileCart(String currency, settings) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (ctx, scrollController) => Column(
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.only(top: 8, bottom: 4),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: Consumer<CartProvider>(
                builder: (ctx, cart, _) => _buildCartPanel(currency, settings),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final settings = settingsProvider.settings;
    final currency = settings.currencySymbol;
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 700;

    return Scaffold(
      body: isWide
          ? Row(
              children: [
                SizedBox(
                  width: (screenWidth * 0.4).clamp(300, 560),
                  child: _buildCartPanel(currency, settings),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: _buildProductPanel(currency),
                ),
              ],
            )
          : _buildProductPanel(currency),
      floatingActionButton: isWide
          ? null
          : Consumer<CartProvider>(
              builder: (ctx, cart, _) => FloatingActionButton.extended(
                backgroundColor: AppTheme.primaryGreen,
                onPressed: () => _showMobileCart(currency, settings),
                icon: Badge(
                  label: Text('${cart.items.length}'),
                  isLabelVisible: cart.items.isNotEmpty,
                  child: const Icon(Icons.shopping_cart, color: Colors.white),
                ),
                label: Text(
                  cart.items.isEmpty
                      ? 'Cart'
                      : '$currency ${moneyFormat(cart.calculateTotal(settings))}',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
    );
  }

  Widget _buildCartPanel(String currency, settings) {
    final cart = Provider.of<CartProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final storeSettings = settingsProvider.settings;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobileCart = screenWidth < 700;

    return Card(
      margin: const EdgeInsets.all(8),
      child: Column(
        children: [
          // Cart header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: AppTheme.scaffoldBg(context),
            child: const Row(
              children: [
                SizedBox(width: 28, child: Text('#', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                Expanded(flex: 3, child: Text('Item', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                SizedBox(width: 80, child: Text('Qty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.center)),
                Expanded(flex: 2, child: Text('Price', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.right)),
                SizedBox(width: 32),
              ],
            ),
          ),

          // Cart items
          Expanded(
            child: cart.items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shopping_cart_outlined,
                            size: 48, color: AppTheme.secondaryText(context)),
                        const SizedBox(height: 8),
                        Text('Cart is empty',
                            style: TextStyle(color: AppTheme.secondaryText(context))),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: cart.items.length,
                    itemBuilder: (ctx, i) {
                      final item = cart.items[i];
                      final product = _products
                          .where((p) => p.id == item.productId)
                          .firstOrNull;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: i % 2 == 0
                              ? AppTheme.surfaceColor(context)
                              : AppTheme.stripe(context),
                          border: Border(
                            bottom: BorderSide(color: AppTheme.border(context)),
                          ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                                width: 28,
                                child: Text('${i + 1}',
                                    style: TextStyle(
                                        color: AppTheme.secondaryText(context), fontSize: 12))),
                            Expanded(
                              flex: 3,
                              child: Text(item.productName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w500, fontSize: 12)),
                            ),
                            SizedBox(
                              width: 80,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  InkWell(
                                    onTap: () => cart.decrementQuantity(i),
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                            color: AppTheme.border(context)),
                                        borderRadius:
                                            BorderRadius.circular(4),
                                      ),
                                      child: const Icon(Icons.remove,
                                          size: 16),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    child: Text('${item.quantity}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600)),
                                  ),
                                  InkWell(
                                    onTap: () =>
                                        cart.incrementQuantity(i, product),
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                            color: AppTheme.border(context)),
                                        borderRadius:
                                            BorderRadius.circular(4),
                                      ),
                                      child: const Icon(Icons.add, size: 16),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                moneyFormat(item.total),
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                            SizedBox(
                              width: 32,
                              child: IconButton(
                                icon: const Icon(Icons.close,
                                    size: 16, color: AppTheme.dangerRed),
                                onPressed: () => cart.removeItem(i),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),

          // Totals + Action buttons (scrollable to prevent overflow)
          Flexible(
            flex: 0,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Totals section
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: AppTheme.border(context))),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Items:', style: TextStyle(fontSize: 13)),
                            Text('${cart.totalItems}',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Subtotal:', style: TextStyle(fontSize: 13)),
                            Text('$currency ${moneyFormat(cart.subtotal)}',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Text('Discount:', style: TextStyle(fontSize: 13)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SizedBox(
                                height: 30,
                                child: TextField(
                                  controller: _discountController,
                                  keyboardType: TextInputType.number,
                                  style: const TextStyle(fontSize: 13),
                                  decoration: const InputDecoration(
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 0),
                                    isDense: true,
                                  ),
                                  onChanged: (val) {
                                    cart.setDiscount(double.tryParse(val) ?? 0);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (storeSettings.chargeTax) ...[
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('VAT (${storeSettings.taxPercentage}%):'),
                              Text(
                                  '$currency ${moneyFormat(cart.calculateTax(storeSettings))}'),
                            ],
                          ),
                        ],
                        const Divider(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('TOTAL:',
                                style: TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.bold)),
                            Flexible(
                              child: Text(
                                '$currency ${moneyFormat(cart.calculateTotal(storeSettings))}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryGreen,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

          // Action buttons
          Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      if (cart.items.isNotEmpty) {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Cancel Order'),
                            content: const Text(
                                'Are you sure you want to cancel this order?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('No'),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.dangerRed),
                                onPressed: () {
                                  cart.clearCart();
                                  _discountController.clear();
                                  Navigator.pop(ctx);
                                  // Close mobile cart bottom sheet if open
                                  if (isMobileCart) Navigator.pop(context);
                                },
                                child: const Text('Yes, Cancel'),
                              ),
                            ],
                          ),
                        );
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.dangerRed),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: const Icon(Icons.cancel, color: AppTheme.dangerRed),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _showHoldDialog,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.infoCyan),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: const Icon(Icons.pan_tool, color: AppTheme.infoCyan),
                  ),
                ),
                if (_holdOrders.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 44,
                    child: OutlinedButton(
                      onPressed: _showHoldOrdersList,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppTheme.accentAmber),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      child: Badge(
                        label: Text('${_holdOrders.length}'),
                        child: const Icon(Icons.shopping_basket,
                            color: AppTheme.accentAmber, size: 18),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.payment, size: 18),
                    label: const Text('PAY',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold)),
                    onPressed: _showPaymentDialog,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductPanel(String currency) {
    return Column(
      children: [
        // Search & Filter
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Search products...',
                    prefixIcon: Icon(Icons.search),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    isDense: true,
                  ),
                  onChanged: _onSearchChanged,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(value: 'All', child: Text('All')),
                    ..._categories.map((c) => DropdownMenuItem(
                          value: c.name,
                          child: Text(
                            c.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        )),
                  ],
                  onChanged: _onCategoryChanged,
                ),
              ),
            ],
          ),
        ),

        // Product List
        Expanded(
          child: _products.isEmpty && !_isLoading
              ? Center(
                  child: Text('No products found',
                      style: TextStyle(color: AppTheme.secondaryText(context))),
                )
              : ListView.builder(
                  controller: _productScrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  itemCount: _products.length + (_hasMore ? 1 : 0),
                  itemBuilder: (ctx, i) {
                    if (i >= _products.length) {
                      // Loading indicator at bottom
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(
                            child: CircularProgressIndicator(strokeWidth: 2)),
                      );
                    }
                    final product = _products[i];
                    return _buildProductTile(product, currency);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildProductTile(Product product, String currency) {
    final cart = Provider.of<CartProvider>(context, listen: false);
    final cartQty = cart.items
        .where((i) => i.productId == product.id)
        .fold<int>(0, (sum, i) => sum + i.quantity);
    final availableQty = product.quantity - cartQty;
    final isExpiredProduct = product.isExpired;
    final isOutOfStock = product.stock == 1 && availableQty <= 0;
    final isLowStock = product.stock == 1 && availableQty > 0 && availableQty <= product.minStock;

    final qtyColor = isOutOfStock
        ? AppTheme.dangerRed
        : isLowStock
            ? AppTheme.accentAmber
            : AppTheme.primaryGreen;

    return Card(
      elevation: isOutOfStock ? 0 : 1,
      margin: const EdgeInsets.symmetric(vertical: 2),
      color: isOutOfStock
          ? (Theme.of(context).brightness == Brightness.dark
              ? Colors.white.withValues(alpha: 0.04)
              : Colors.grey.shade100)
          : isExpiredProduct
              ? AppTheme.dangerRed.withValues(alpha: 0.05)
              : null,
      child: InkWell(
        onTap: () => _addToCart(product),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              // Icon
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.medication,
                    color: AppTheme.primaryGreen, size: 18),
              ),
              const SizedBox(width: 10),
              // Name + expired badge
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isExpiredProduct
                            ? AppTheme.dangerRed
                            : AppTheme.primaryText(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (isExpiredProduct)
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppTheme.dangerRed,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: const Text('EXPIRED',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Price
              Text(
                '$currency${moneyFormat(product.price)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryGreen,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 10),
              // Qty badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: qtyColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$availableQty',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: qtyColor,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Add to cart button
              SizedBox(
                width: 28,
                height: 28,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  iconSize: 18,
                  icon: Icon(
                    cartQty > 0 ? Icons.add_circle : Icons.add_shopping_cart,
                    color: isOutOfStock || isExpiredProduct
                        ? Colors.grey
                        : AppTheme.primaryGreen,
                  ),
                  onPressed: isOutOfStock || isExpiredProduct
                      ? null
                      : () => _addToCart(product),
                  tooltip: 'Add to cart',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHoldOrdersList() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Open Tabs'),
        content: SizedBox(
          width: 500,
          height: 400,
          child: _holdOrders.isEmpty
              ? const Center(child: Text('No open tabs'))
              : ListView.builder(
                  itemCount: _holdOrders.length,
                  itemBuilder: (ctx, i) {
                    final order = _holdOrders[i];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.infoCyan,
                          child: Text('${i + 1}',
                              style: const TextStyle(color: Colors.white)),
                        ),
                        title: Text(order.refNumber.isNotEmpty
                            ? order.refNumber
                            : 'Order #${order.orderId}'),
                        subtitle: Text(
                            '${order.cartItems.length} items - ${Provider.of<SettingsProvider>(context, listen: false).currencySymbol}${moneyFormat(order.total)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.shopping_basket,
                                  color: AppTheme.primaryGreen),
                              onPressed: () {
                                Navigator.pop(ctx);
                                _loadHoldOrder(order);
                              },
                              tooltip: 'Load Order',
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete,
                                  color: AppTheme.dangerRed),
                              onPressed: () async {
                                await _db.deleteTransaction(order.id!);
                                _reloadHoldOrders();
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                              tooltip: 'Delete',
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _productScrollController.dispose();
    _searchController.dispose();
    _discountController.dispose();
    super.dispose();
  }
}
