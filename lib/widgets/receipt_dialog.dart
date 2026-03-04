import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/transaction.dart';
import '../providers/settings_provider.dart';
import '../utils/app_theme.dart';
import '../utils/helpers.dart';

class ReceiptDialog extends StatelessWidget {
  final Transaction transaction;

  const ReceiptDialog({super.key, required this.transaction});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context).settings;
    final currency = settings.currencySymbol;
    final items = transaction.cartItems;

    return Dialog(
      child: Container(
        width: 420,
        constraints: const BoxConstraints(maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Receipt',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.print,
                            color: AppTheme.primaryGreen),
                        onPressed: () => _printReceipt(context),
                        tooltip: 'Print',
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Receipt content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    // Store info
                    if (settings.storeName.isNotEmpty) ...[
                      Text(settings.storeName,
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                    ],
                    if (settings.addressOne.isNotEmpty)
                      Text(settings.addressOne,
                          style:
                              TextStyle(fontSize: 12, color: AppTheme.secondaryText(context))),
                    if (settings.addressTwo.isNotEmpty)
                      Text(settings.addressTwo,
                          style:
                              TextStyle(fontSize: 12, color: AppTheme.secondaryText(context))),
                    if (settings.contact.isNotEmpty)
                      Text('Tel: ${settings.contact}',
                          style:
                              TextStyle(fontSize: 12, color: AppTheme.secondaryText(context))),
                    if (settings.vatNumber.isNotEmpty)
                      Text('VAT: ${settings.vatNumber}',
                          style:
                              TextStyle(fontSize: 12, color: AppTheme.secondaryText(context))),
                    const Divider(height: 24),

                    // Order info
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Order #${transaction.orderId}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        Text(formatDateTime(transaction.date),
                            style: TextStyle(
                                fontSize: 12, color: AppTheme.secondaryText(context))),
                      ],
                    ),
                    if (transaction.refNumber.isNotEmpty)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Ref: ${transaction.refNumber}',
                            style: const TextStyle(fontSize: 12)),
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Cashier: ${transaction.userName}',
                          style: const TextStyle(fontSize: 12)),
                    ),
                    const Divider(height: 16),

                    // Items header
                    const Row(
                      children: [
                        Expanded(
                            flex: 4,
                            child: Text('Item',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 12))),
                        SizedBox(
                            width: 40,
                            child: Text('Qty',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 12),
                                textAlign: TextAlign.center)),
                        Expanded(
                            flex: 2,
                            child: Text('Price',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 12),
                                textAlign: TextAlign.right)),
                      ],
                    ),
                    const Divider(height: 8),

                    // Items
                    ...items.map((item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Expanded(
                                  flex: 4,
                                  child: Text(item.productName,
                                      style: const TextStyle(fontSize: 12))),
                              SizedBox(
                                  width: 40,
                                  child: Text('${item.quantity}',
                                      style: const TextStyle(fontSize: 12),
                                      textAlign: TextAlign.center)),
                              Expanded(
                                  flex: 2,
                                  child: Text(
                                      '$currency${moneyFormat(item.total)}',
                                      style: const TextStyle(fontSize: 12),
                                      textAlign: TextAlign.right)),
                            ],
                          ),
                        )),
                    const Divider(height: 16),

                    // Totals
                    _totalRow('Subtotal', '$currency ${moneyFormat(transaction.subtotal)}'),
                    if (transaction.discount > 0)
                      _totalRow('Discount',
                          '-$currency ${moneyFormat(transaction.discount)}'),
                    if (transaction.tax > 0)
                      _totalRow('VAT', '$currency ${moneyFormat(transaction.tax)}'),
                    const Divider(height: 8),
                    _totalRow(
                      'TOTAL',
                      '$currency ${moneyFormat(transaction.total)}',
                      isBold: true,
                      fontSize: 16,
                    ),

                    if (transaction.status == 1) ...[
                      const SizedBox(height: 8),
                      _totalRow(
                          'Paid', '$currency ${moneyFormat(transaction.paid)}'),
                      _totalRow('Change',
                          '$currency ${moneyFormat(transaction.change)}'),
                      _totalRow('Method', transaction.paymentType),
                    ],

                    if (settings.footer.isNotEmpty) ...[
                      const Divider(height: 16),
                      Text(settings.footer,
                          style: TextStyle(
                              fontSize: 11, color: AppTheme.secondaryText(context)),
                          textAlign: TextAlign.center),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _totalRow(String label, String value,
      {bool isBold = false, double fontSize = 13}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: isBold ? FontWeight.bold : null)),
          Text(value,
              style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: isBold ? FontWeight.bold : null)),
        ],
      ),
    );
  }

  Future<void> _printReceipt(BuildContext context) async {
    final settings =
        Provider.of<SettingsProvider>(context, listen: false).settings;
    final currency = settings.currencySymbol;
    final items = transaction.cartItems;

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(80 * PdfPageFormat.mm, double.infinity,
            marginAll: 5 * PdfPageFormat.mm),
        build: (pw.Context pdfCtx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              if (settings.storeName.isNotEmpty)
                pw.Text(settings.storeName,
                    style: pw.TextStyle(
                        fontSize: 16, fontWeight: pw.FontWeight.bold)),
              if (settings.addressOne.isNotEmpty)
                pw.Text(settings.addressOne,
                    style: const pw.TextStyle(fontSize: 10)),
              if (settings.addressTwo.isNotEmpty)
                pw.Text(settings.addressTwo,
                    style: const pw.TextStyle(fontSize: 10)),
              if (settings.contact.isNotEmpty)
                pw.Text('Tel: ${settings.contact}',
                    style: const pw.TextStyle(fontSize: 10)),
              pw.Divider(),
              pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Order #${transaction.orderId}',
                        style: const pw.TextStyle(fontSize: 9)),
                    pw.Text(formatDateTime(transaction.date),
                        style: const pw.TextStyle(fontSize: 9)),
                  ]),
              pw.Text('Cashier: ${transaction.userName}',
                  style: const pw.TextStyle(fontSize: 9)),
              pw.Divider(),
              // Items
              ...items.map((item) => pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Expanded(
                          child: pw.Text(item.productName,
                              style: const pw.TextStyle(fontSize: 10))),
                      pw.Text('x${item.quantity}',
                          style: const pw.TextStyle(fontSize: 10)),
                      pw.SizedBox(width: 4),
                      pw.Text('$currency${moneyFormat(item.total)}',
                          style: const pw.TextStyle(fontSize: 10)),
                    ],
                  )),
              pw.Divider(),
              pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Total',
                        style: pw.TextStyle(
                            fontSize: 14, fontWeight: pw.FontWeight.bold)),
                    pw.Text('$currency ${moneyFormat(transaction.total)}',
                        style: pw.TextStyle(
                            fontSize: 14, fontWeight: pw.FontWeight.bold)),
                  ]),
              if (settings.footer.isNotEmpty) ...[
                pw.Divider(),
                pw.Text(settings.footer,
                    style: const pw.TextStyle(fontSize: 9),
                    textAlign: pw.TextAlign.center),
              ],
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }
}
