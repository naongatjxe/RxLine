import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../models/settings.dart';
import '../../providers/settings_provider.dart';
import '../../utils/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _storeNameCtrl;
  late TextEditingController _addressOneCtrl;
  late TextEditingController _addressTwoCtrl;
  late TextEditingController _contactCtrl;
  late TextEditingController _vatNumberCtrl;
  late TextEditingController _currencyCtrl;
  late TextEditingController _taxPercentCtrl;
  late TextEditingController _footerCtrl;
  bool _chargeTax = false;
  String _logoPath = '';
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _storeNameCtrl = TextEditingController();
    _addressOneCtrl = TextEditingController();
    _addressTwoCtrl = TextEditingController();
    _contactCtrl = TextEditingController();
    _vatNumberCtrl = TextEditingController();
    _currencyCtrl = TextEditingController();
    _taxPercentCtrl = TextEditingController();
    _footerCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _storeNameCtrl.dispose();
    _addressOneCtrl.dispose();
    _addressTwoCtrl.dispose();
    _contactCtrl.dispose();
    _vatNumberCtrl.dispose();
    _currencyCtrl.dispose();
    _taxPercentCtrl.dispose();
    _footerCtrl.dispose();
    super.dispose();
  }

  void _initFromSettings(StoreSettings settings) {
    if (_initialized) return;
    _storeNameCtrl.text = settings.storeName;
    _addressOneCtrl.text = settings.addressOne;
    _addressTwoCtrl.text = settings.addressTwo;
    _contactCtrl.text = settings.contact;
    _vatNumberCtrl.text = settings.vatNumber;
    _currencyCtrl.text = settings.currencySymbol;
    _taxPercentCtrl.text = settings.taxPercentage.toString();
    _footerCtrl.text = settings.footer;
    _chargeTax = settings.chargeTax;
    _logoPath = settings.logo;
    _initialized = true;
  }

  @override
  Widget build(BuildContext context) {
    final settingsProvider = Provider.of<SettingsProvider>(context);
    _initFromSettings(settingsProvider.settings);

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
                const Text('Settings',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                FilledButton.icon(
                  onPressed: _saveSettings,
                  icon: const Icon(Icons.save, size: 18),
                  label: const Text('Save'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Card(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 600;
                        final storeInfoColumn = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Store Information',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                              // Logo
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: _pickLogo,
                                    child: Container(
                                      width: 80,
                                      height: 80,
                                      decoration: BoxDecoration(
                                        color: Colors.grey[200],
                                        borderRadius:
                                            BorderRadius.circular(8),
                                        image: _logoPath.isNotEmpty
                                            ? DecorationImage(
                                                image:
                                                    FileImage(File(_logoPath)),
                                                fit: BoxFit.cover)
                                            : null,
                                      ),
                                      child: _logoPath.isEmpty
                                          ? Icon(Icons.store,
                                              size: 36,
                                              color: AppTheme.secondaryText(context))
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text('Store Logo'),
                                      TextButton(
                                        onPressed: _pickLogo,
                                        child: const Text('Change Logo'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _storeNameCtrl,
                                decoration: const InputDecoration(
                                    labelText: 'Store Name',
                                    border: OutlineInputBorder()),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _addressOneCtrl,
                                decoration: const InputDecoration(
                                    labelText: 'Address Line 1',
                                    border: OutlineInputBorder()),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _addressTwoCtrl,
                                decoration: const InputDecoration(
                                    labelText: 'Address Line 2',
                                    border: OutlineInputBorder()),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _contactCtrl,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                    labelText: 'Contact Number',
                                    border: OutlineInputBorder()),
                              ),
                            ],
                          );
                        final taxColumn = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Tax & Currency',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _vatNumberCtrl,
                                decoration: const InputDecoration(
                                    labelText: 'VAT Number',
                                    border: OutlineInputBorder()),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: _currencyCtrl,
                                      decoration: const InputDecoration(
                                          labelText: 'Currency Symbol',
                                          border: OutlineInputBorder()),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _taxPercentCtrl,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                              decimal: true),
                                      decoration: const InputDecoration(
                                          labelText: 'Tax %',
                                          border: OutlineInputBorder()),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              SwitchListTile(
                                title: const Text('Charge Tax'),
                                value: _chargeTax,
                                onChanged: (v) =>
                                    setState(() => _chargeTax = v),
                                contentPadding: EdgeInsets.zero,
                              ),
                              const Divider(height: 24),
                              const Text('Receipt',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _footerCtrl,
                                maxLines: 3,
                                decoration: const InputDecoration(
                                    labelText: 'Receipt Footer Message',
                                    border: OutlineInputBorder()),
                              ),
                            ],
                          );
                        if (isWide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: storeInfoColumn),
                              const SizedBox(width: 24),
                              Expanded(child: taxColumn),
                            ],
                          );
                        } else {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              storeInfoColumn,
                              const SizedBox(height: 24),
                              taxColumn,
                            ],
                          );
                        }
                      },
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

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final img =
        await picker.pickImage(source: ImageSource.gallery, maxWidth: 400);
    if (img != null) {
      setState(() => _logoPath = img.path);
    }
  }

  Future<void> _saveSettings() async {
    final settingsProvider =
        Provider.of<SettingsProvider>(context, listen: false);

    final newSettings = StoreSettings(
      storeName: _storeNameCtrl.text.trim(),
      addressOne: _addressOneCtrl.text.trim(),
      addressTwo: _addressTwoCtrl.text.trim(),
      contact: _contactCtrl.text.trim(),
      vatNumber: _vatNumberCtrl.text.trim(),
      currencySymbol: _currencyCtrl.text.trim(),
      taxPercentage: double.tryParse(_taxPercentCtrl.text) ?? 0,
      chargeTax: _chargeTax,
      footer: _footerCtrl.text.trim(),
      logo: _logoPath,
    );

    await settingsProvider.saveSettings(newSettings);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Settings saved successfully'),
          backgroundColor: AppTheme.primaryGreen,
        ),
      );
    }
  }
}
