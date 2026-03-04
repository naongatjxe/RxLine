class AppUser {
  int? id;
  String fullname;
  String username;
  String password;
  String status;
  int permPos;
  int permProducts;
  int permCategories;
  int permRestock;
  int permReturns;
  int permTransactions;
  int permUsers;
  int permSettings;

  AppUser({
    this.id,
    required this.fullname,
    required this.username,
    required this.password,
    this.status = '',
    this.permPos = 0,
    this.permProducts = 0,
    this.permCategories = 0,
    this.permRestock = 0,
    this.permReturns = 0,
    this.permTransactions = 0,
    this.permUsers = 0,
    this.permSettings = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fullname': fullname,
      'username': username,
      'password': password,
      'status': status,
      'perm_pos': permPos,
      'perm_products': permProducts,
      'perm_categories': permCategories,
      'perm_restock': permRestock,
      'perm_returns': permReturns,
      'perm_transactions': permTransactions,
      'perm_users': permUsers,
      'perm_settings': permSettings,
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'] as int?,
      fullname: map['fullname'] as String? ?? '',
      username: map['username'] as String? ?? '',
      password: map['password'] as String? ?? '',
      status: map['status'] as String? ?? '',
      permPos: map['perm_pos'] as int? ?? 0,
      permProducts: map['perm_products'] as int? ?? 0,
      permCategories: map['perm_categories'] as int? ?? 0,
      permRestock: map['perm_restock'] as int? ?? 0,
      permReturns: map['perm_returns'] as int? ?? 0,
      permTransactions: map['perm_transactions'] as int? ?? 0,
      permUsers: map['perm_users'] as int? ?? 0,
      permSettings: map['perm_settings'] as int? ?? 0,
    );
  }

  bool hasPermission(String perm) {
    switch (perm) {
      case 'perm_pos':
        return permPos == 1;
      case 'perm_products':
        return permProducts == 1;
      case 'perm_categories':
        return permCategories == 1;
      case 'perm_restock':
        return permRestock == 1;
      case 'perm_returns':
        return permReturns == 1;
      case 'perm_transactions':
        return permTransactions == 1;
      case 'perm_users':
        return permUsers == 1;
      case 'perm_settings':
        return permSettings == 1;
      default:
        return false;
    }
  }

  bool get isAdmin => id == 1;
}
