import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../models/settings.dart';
import '../providers/settings_provider.dart';
import '../utils/app_theme.dart';
import '../utils/helpers.dart';

class PaymentDialog extends StatefulWidget {
  final Function(Transaction) onPaymentComplete;

  const PaymentDialog({super.key, required this.onPaymentComplete});

  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  String _paymentType = 'Cash';
  String _paymentAmount = '';
  final _cardInfoController = TextEditingController();

  double get _paymentValue => double.tryParse(_paymentAmount) ?? 0;

  void _appendDigit(String digit) {
    setState(() {
      if (digit == '.' && _paymentAmount.contains('.')) return;
      _paymentAmount += digit;
    });
  }

  void _deleteDigit() {
    setState(() {
      if (_paymentAmount.isNotEmpty) {
        _paymentAmount = _paymentAmount.substring(0, _paymentAmount.length - 1);
      }
    });
  }

  void _clearAmount() {
    setState(() => _paymentAmount = '');
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    final settings = Provider.of<SettingsProvider>(context).settings;
    final currency = settings.currencySymbol;
    final total = cart.calculateTotal(settings);
    final change = _paymentValue >= total ? _paymentValue - total : 0.0;
    final canConfirm = _paymentValue >= total;

    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final dialogWidth = screenWidth < 640 ? screenWidth * 0.95 : 600.0;
    final isNarrow = dialogWidth < 500;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      child: Container(
        width: dialogWidth,
        constraints: BoxConstraints(maxHeight: screenHeight * 0.9),
        padding: EdgeInsets.all(isNarrow ? 12 : 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Payment',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const Divider(),
            Flexible(
              child: SingleChildScrollView(
                child: isNarrow
                    ? _buildNarrowLayout(currency, total, change, canConfirm, cart, settings)
                    : _buildWideLayout(currency, total, change, canConfirm, cart, settings),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountDisplays(String currency, double total, double change) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white.withValues(alpha: 0.06)
                : AppTheme.background,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total: $currency', style: const TextStyle(fontSize: 14)),
              Text(moneyFormat(total),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: AppTheme.border(context)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Payment: $currency',
                  style: const TextStyle(fontSize: 14)),
              Text(
                  _paymentAmount.isEmpty
                      ? '0.00'
                      : moneyFormat(_paymentValue),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCardInfo() {
    if (_paymentType != 'Card') return const SizedBox.shrink();
    return Column(
      children: [
        TextField(
          controller: _cardInfoController,
          decoration: const InputDecoration(
            labelText: 'Card Info',
            hintText: 'Card number or reference',
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildChangeAndConfirm(
      String currency, double change, bool canConfirm,
      CartProvider cart, StoreSettings settings) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                const Text('Change', style: TextStyle(fontSize: 11)),
                Text(
                  '$currency ${moneyFormat(change)}',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryBlue),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 44,
            child: ElevatedButton(
              onPressed: canConfirm
                  ? () async {
                      final auth = Provider.of<AuthProvider>(
                          context, listen: false);
                      final nav = Navigator.of(context);
                      final transaction = await cart.submitOrder(
                        settings: settings,
                        userId: auth.currentUser!.id!,
                        userName: auth.currentUser!.fullname,
                        status: 1,
                        paid: _paymentValue,
                        paymentType: _paymentType,
                        paymentInfo: _cardInfoController.text,
                      );
                      cart.clearCart();
                      if (mounted) {
                        nav.pop();
                        widget.onPaymentComplete(transaction);
                      }
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                disabledBackgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? Colors.grey.shade700
                  : Colors.grey.shade300,
              ),
              child: const Text('Confirm',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWideLayout(String currency, double total, double change,
      bool canConfirm, CartProvider cart, StoreSettings settings) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Column(
            children: [
              _buildPaymentMethodBtn('Cash', Icons.money),
              const SizedBox(height: 8),
              _buildPaymentMethodBtn('Card', Icons.credit_card),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            children: [
              _buildAmountDisplays(currency, total, change),
              const SizedBox(height: 12),
              _buildKeypad(),
              const SizedBox(height: 12),
              _buildCardInfo(),
              _buildChangeAndConfirm(
                  currency, change, canConfirm, cart, settings),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNarrowLayout(String currency, double total, double change,
      bool canConfirm, CartProvider cart, StoreSettings settings) {
    return Column(
      children: [
        // Payment methods as a row on narrow screens
        Row(
          children: [
            Expanded(child: _buildPaymentMethodBtn('Cash', Icons.money)),
            const SizedBox(width: 8),
            Expanded(child: _buildPaymentMethodBtn('Card', Icons.credit_card)),
          ],
        ),
        const SizedBox(height: 12),
        _buildAmountDisplays(currency, total, change),
        const SizedBox(height: 12),
        _buildKeypad(),
        const SizedBox(height: 12),
        _buildCardInfo(),
        _buildChangeAndConfirm(currency, change, canConfirm, cart, settings),
      ],
    );
  }

  Widget _buildPaymentMethodBtn(String method, IconData icon) {
    final isSelected = _paymentType == method;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        icon: Icon(icon,
            color: isSelected ? Colors.white : AppTheme.primaryText(context)),
        label: Text(method,
            style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.primaryText(context))),
        style: OutlinedButton.styleFrom(
          backgroundColor:
              isSelected ? AppTheme.primaryGreen : Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        onPressed: () => setState(() => _paymentType = method),
      ),
    );
  }

  Widget _buildKeypad() {
    return Column(
      children: [
        Row(children: [
          _keyBtn('1'), _keyBtn('2'), _keyBtn('3'),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          _keyBtn('4'), _keyBtn('5'), _keyBtn('6'),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          _keyBtn('7'), _keyBtn('8'), _keyBtn('9'),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          _keyBtnAction('⌫', AppTheme.warningAmber, _deleteDigit),
          _keyBtn('0'),
          _keyBtn('.'),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: SizedBox(
                height: 38,
                child: ElevatedButton(
                  onPressed: _clearAmount,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.dangerRed,
                    padding: EdgeInsets.zero,
                  ),
                  child: const Text('AC', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ),
        ]),
      ],
    );
  }

  Widget _keyBtn(String label) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: SizedBox(
          height: 38,
          child: ElevatedButton(
            onPressed: () => _appendDigit(label),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              padding: EdgeInsets.zero,
            ),
            child: Text(label, style: const TextStyle(fontSize: 16)),
          ),
        ),
      ),
    );
  }

  Widget _keyBtnAction(String label, Color color, VoidCallback onPressed) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: SizedBox(
          height: 38,
          child: ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              padding: EdgeInsets.zero,
            ),
            child: Text(label, style: const TextStyle(fontSize: 16)),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _cardInfoController.dispose();
    super.dispose();
  }
}
