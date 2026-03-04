import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/app_theme.dart';

class HoldOrderDialog extends StatefulWidget {
  final VoidCallback onHoldComplete;

  const HoldOrderDialog({super.key, required this.onHoldComplete});

  @override
  State<HoldOrderDialog> createState() => _HoldOrderDialogState();
}

class _HoldOrderDialogState extends State<HoldOrderDialog> {
  final _refController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Hold Order'),
      content: SizedBox(
        width: 350,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _refController,
              decoration: const InputDecoration(
                labelText: 'Reference',
                hintText: 'Enter a reference for this order',
                prefixIcon: Icon(Icons.tag),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'This order will be saved and can be loaded later.',
              style: TextStyle(color: AppTheme.bodyText, fontSize: 13),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          icon: const Icon(Icons.pan_tool),
          label: const Text('Hold Order'),
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.infoCyan),
          onPressed: () async {
            final cart = Provider.of<CartProvider>(context, listen: false);
            final auth = Provider.of<AuthProvider>(context, listen: false);
            final settings =
                Provider.of<SettingsProvider>(context, listen: false).settings;

            cart.setRefNumber(_refController.text);

            await cart.holdOrder(
              settings: settings,
              userId: auth.currentUser!.id!,
              userName: auth.currentUser!.fullname,
            );

            cart.clearCart();
            widget.onHoldComplete();
            if (context.mounted) Navigator.pop(context);
          },
        ),
      ],
    );
  }

  @override
  void dispose() {
    _refController.dispose();
    super.dispose();
  }
}
