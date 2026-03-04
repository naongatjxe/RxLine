class StoreSettings {
  int? id;
  String storeName;
  String addressOne;
  String addressTwo;
  String contact;
  String vatNumber;
  String currencySymbol;
  double taxPercentage;
  bool chargeTax;
  String footer;
  String logo;

  StoreSettings({
    this.id = 1,
    this.storeName = '',
    this.addressOne = '',
    this.addressTwo = '',
    this.contact = '',
    this.vatNumber = '',
    this.currencySymbol = '\$',
    this.taxPercentage = 0,
    this.chargeTax = false,
    this.footer = '',
    this.logo = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'storeName': storeName,
      'addressOne': addressOne,
      'addressTwo': addressTwo,
      'contact': contact,
      'vatNumber': vatNumber,
      'currencySymbol': currencySymbol,
      'taxPercentage': taxPercentage,
      'chargeTax': chargeTax ? 1 : 0,
      'footer': footer,
      'logo': logo,
    };
  }

  factory StoreSettings.fromMap(Map<String, dynamic> map) {
    return StoreSettings(
      id: map['id'] as int? ?? 1,
      storeName: map['storeName'] as String? ?? '',
      addressOne: map['addressOne'] as String? ?? '',
      addressTwo: map['addressTwo'] as String? ?? '',
      contact: map['contact'] as String? ?? '',
      vatNumber: map['vatNumber'] as String? ?? '',
      currencySymbol: map['currencySymbol'] as String? ?? '\$',
      taxPercentage: (map['taxPercentage'] as num?)?.toDouble() ?? 0,
      chargeTax: (map['chargeTax'] as int? ?? 0) == 1,
      footer: map['footer'] as String? ?? '',
      logo: map['logo'] as String? ?? '',
    );
  }
}
