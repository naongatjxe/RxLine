import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:bcrypt/bcrypt.dart';
import 'package:flutter/foundation.dart' hide Category;
import '../models/product.dart';
import '../models/user.dart';
import '../models/customer.dart';
import '../models/category.dart';
import '../models/transaction.dart' as models;
import '../models/settings.dart';
import '../models/restock.dart';
import '../models/product_return.dart';
import 'seed_data.dart';

// Top-level functions for compute() isolate
String _hashPassword(String password) {
  return BCrypt.hashpw(password, BCrypt.gensalt());
}

bool _checkPassword(List<String> args) {
  return BCrypt.checkpw(args[0], args[1]);
}

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static DatabaseHelper get instance => _instance;
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'pharmaspot.db');

    return await openDatabase(
      path,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        barcode INTEGER DEFAULT 0,
        category TEXT DEFAULT '',
        price REAL DEFAULT 0,
        quantity INTEGER DEFAULT 0,
        minStock INTEGER DEFAULT 1,
        stock INTEGER DEFAULT 1,
        expirationDate TEXT DEFAULT '',
        img TEXT DEFAULT '',
        createdAt TEXT DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fullname TEXT NOT NULL,
        username TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        status TEXT DEFAULT '',
        perm_pos INTEGER DEFAULT 0,
        perm_products INTEGER DEFAULT 0,
        perm_categories INTEGER DEFAULT 0,
        perm_restock INTEGER DEFAULT 0,
        perm_returns INTEGER DEFAULT 0,
        perm_transactions INTEGER DEFAULT 0,
        perm_users INTEGER DEFAULT 0,
        perm_settings INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT DEFAULT '',
        email TEXT DEFAULT '',
        address TEXT DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        orderId TEXT NOT NULL,
        refNumber TEXT DEFAULT '',
        discount REAL DEFAULT 0,
        customer TEXT DEFAULT 'Walk in customer',
        customerId INTEGER DEFAULT 0,
        status INTEGER DEFAULT 0,
        subtotal REAL DEFAULT 0,
        tax REAL DEFAULT 0,
        total REAL DEFAULT 0,
        paid REAL DEFAULT 0,
        change_amount REAL DEFAULT 0,
        paymentType TEXT DEFAULT 'Cash',
        paymentInfo TEXT DEFAULT '',
        items TEXT DEFAULT '[]',
        date TEXT DEFAULT '',
        userId INTEGER DEFAULT 0,
        userName TEXT DEFAULT '',
        till INTEGER DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE settings (
        id INTEGER PRIMARY KEY,
        storeName TEXT DEFAULT '',
        addressOne TEXT DEFAULT '',
        addressTwo TEXT DEFAULT '',
        contact TEXT DEFAULT '',
        vatNumber TEXT DEFAULT '',
        currencySymbol TEXT DEFAULT '\$',
        taxPercentage REAL DEFAULT 0,
        chargeTax INTEGER DEFAULT 0,
        footer TEXT DEFAULT '',
        logo TEXT DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE restocks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        productId INTEGER NOT NULL,
        productName TEXT DEFAULT '',
        quantity INTEGER DEFAULT 0,
        supplier TEXT DEFAULT '',
        cost REAL DEFAULT 0,
        addedBy TEXT DEFAULT '',
        date TEXT DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE returns (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        productId INTEGER NOT NULL,
        productName TEXT DEFAULT '',
        quantity INTEGER DEFAULT 0,
        reason TEXT DEFAULT '',
        addedBy TEXT DEFAULT '',
        date TEXT DEFAULT ''
      )
    ''');

    // Create default admin user
    final hashedPassword = await compute(_hashPassword, 'admin');
    await db.insert('users', {
      'fullname': 'Administrator',
      'username': 'admin',
      'password': hashedPassword,
      'status': '',
      'perm_pos': 1,
      'perm_products': 1,
      'perm_categories': 1,
      'perm_restock': 1,
      'perm_returns': 1,
      'perm_transactions': 1,
      'perm_users': 1,
      'perm_settings': 1,
    });

    // Add indexes for fast search & filtering
    await _createIndexes(db);

    // Seed initial product catalog and categories
    await SeedData.seedDatabase(db);
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute('CREATE INDEX IF NOT EXISTS idx_products_name ON products(name)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_products_category ON products(category)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_products_barcode ON products(barcode)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_products_name_category ON products(name, category)');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Seed products & categories if not already present
      final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM products'),
      );
      if (count == null || count == 0) {
        await SeedData.seedDatabase(db);
      }
    }
    if (oldVersion < 3) {
      await _createIndexes(db);
    }
  }

  // ======================== PRODUCTS ========================

  Future<int> insertProduct(Product product) async {
    final db = await database;
    return await db.insert('products', product.toMap()..remove('id'));
  }

  Future<List<Product>> getProducts() async {
    final db = await database;
    final maps = await db.query('products', orderBy: 'name ASC');
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  /// Paginated & filtered product query for POS / inventory screens.
  /// Returns [limit] products at [offset], optionally filtered by [category]
  /// and/or [search] text (matches name via LIKE).
  Future<List<Product>> searchProducts({
    String? search,
    String? category,
    int limit = 50,
    int offset = 0,
  }) async {
    final db = await database;
    String where = '1=1';
    List<dynamic> args = [];

    if (category != null && category.isNotEmpty && category != 'All') {
      where += ' AND category = ?';
      args.add(category);
    }
    if (search != null && search.isNotEmpty) {
      where += ' AND name LIKE ?';
      args.add('%$search%');
    }

    final maps = await db.query(
      'products',
      where: where,
      whereArgs: args,
      orderBy: 'name ASC',
      limit: limit,
      offset: offset,
    );
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  /// Returns total count of products matching the filter (for pagination).
  Future<int> countProducts({String? search, String? category}) async {
    final db = await database;
    String where = '1=1';
    List<dynamic> args = [];

    if (category != null && category.isNotEmpty && category != 'All') {
      where += ' AND category = ?';
      args.add(category);
    }
    if (search != null && search.isNotEmpty) {
      where += ' AND name LIKE ?';
      args.add('%$search%');
    }

    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM products WHERE $where',
      args,
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<Product?> getProduct(int id) async {
    final db = await database;
    final maps = await db.query('products', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Product.fromMap(maps.first);
  }

  Future<Product?> getProductByBarcode(int barcode) async {
    final db = await database;
    final maps = await db.query('products', where: 'barcode = ?', whereArgs: [barcode]);
    if (maps.isEmpty) return null;
    return Product.fromMap(maps.first);
  }

  Future<int> updateProduct(Product product) async {
    final db = await database;
    return await db.update('products', product.toMap(),
        where: 'id = ?', whereArgs: [product.id]);
  }

  Future<int> deleteProduct(int id) async {
    final db = await database;
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  /// Returns products expiring within [days] from now (not already expired).
  Future<List<Product>> getExpiringProducts({int days = 30}) async {
    final db = await database;
    final now = DateTime.now();
    final futureDate = now.add(Duration(days: days));
    final nowStr = now.toIso8601String().substring(0, 10);
    final futureStr = futureDate.toIso8601String().substring(0, 10);

    final maps = await db.query(
      'products',
      where: "expirationDate != '' AND expirationDate >= ? AND expirationDate <= ?",
      whereArgs: [nowStr, futureStr],
      orderBy: 'expirationDate ASC',
    );
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  /// Returns products that are already expired.
  Future<List<Product>> getExpiredProducts() async {
    final db = await database;
    final nowStr = DateTime.now().toIso8601String().substring(0, 10);

    final maps = await db.query(
      'products',
      where: "expirationDate != '' AND expirationDate < ?",
      whereArgs: [nowStr],
      orderBy: 'expirationDate ASC',
    );
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  Future<void> decrementInventory(List<Map<String, dynamic>> items) async {
    final db = await database;
    for (final item in items) {
      final productId = item['productId'] as int;
      final qty = item['quantity'] as int;
      await db.rawUpdate(
        'UPDATE products SET quantity = quantity - ? WHERE id = ? AND quantity >= ?',
        [qty, productId, qty],
      );
    }
  }

  // ======================== USERS ========================

  Future<int> insertUser(AppUser user) async {
    final db = await database;
    return await db.insert('users', user.toMap()..remove('id'));
  }

  Future<List<AppUser>> getUsers() async {
    final db = await database;
    final maps = await db.query('users', orderBy: 'id ASC');
    return maps.map((map) => AppUser.fromMap(map)).toList();
  }

  Future<AppUser?> getUser(int id) async {
    final db = await database;
    final maps = await db.query('users', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return AppUser.fromMap(maps.first);
  }

  Future<AppUser?> login(String username, String password) async {
    final db = await database;
    final maps = await db.query('users',
        where: 'username = ?', whereArgs: [username]);
    if (maps.isEmpty) return null;
    final user = AppUser.fromMap(maps.first);
    final matched = await compute(_checkPassword, [password, user.password]);
    if (matched) {
      await db.update(
        'users',
        {'status': 'Logged In_${DateTime.now().toIso8601String()}'},
        where: 'id = ?',
        whereArgs: [user.id],
      );
      return user;
    }
    return null;
  }

  Future<void> logout(int userId) async {
    final db = await database;
    await db.update(
      'users',
      {'status': 'Logged Out_${DateTime.now().toIso8601String()}'},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  Future<int> updateUser(AppUser user) async {
    final db = await database;
    return await db.update('users', user.toMap(),
        where: 'id = ?', whereArgs: [user.id]);
  }

  Future<int> deleteUser(int id) async {
    final db = await database;
    return await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }

  // ======================== CUSTOMERS ========================

  Future<int> insertCustomer(Customer customer) async {
    final db = await database;
    return await db.insert('customers', customer.toMap()..remove('id'));
  }

  Future<List<Customer>> getCustomers() async {
    final db = await database;
    final maps = await db.query('customers', orderBy: 'name ASC');
    return maps.map((map) => Customer.fromMap(map)).toList();
  }

  Future<int> updateCustomer(Customer customer) async {
    final db = await database;
    return await db.update('customers', customer.toMap(),
        where: 'id = ?', whereArgs: [customer.id]);
  }

  Future<int> deleteCustomer(int id) async {
    final db = await database;
    return await db.delete('customers', where: 'id = ?', whereArgs: [id]);
  }

  // ======================== CATEGORIES ========================

  Future<int> insertCategory(Category category) async {
    final db = await database;
    return await db.insert('categories', category.toMap()..remove('id'));
  }

  Future<List<Category>> getCategories() async {
    final db = await database;
    final maps = await db.query('categories', orderBy: 'name ASC');
    return maps.map((map) => Category.fromMap(map)).toList();
  }

  Future<int> updateCategory(Category category) async {
    final db = await database;
    return await db.update('categories', category.toMap(),
        where: 'id = ?', whereArgs: [category.id]);
  }

  Future<int> deleteCategory(int id) async {
    final db = await database;
    return await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  // ======================== TRANSACTIONS ========================

  Future<int> insertTransaction(models.Transaction transaction) async {
    final db = await database;
    return await db.insert('transactions', transaction.toMap()..remove('id'));
  }

  Future<List<models.Transaction>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    int? userId,
    int? status,
    int? till,
  }) async {
    final db = await database;
    String where = '1 = 1';
    List<dynamic> args = [];

    if (startDate != null) {
      where += ' AND date >= ?';
      args.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      where += ' AND date <= ?';
      // Extend to end of day so transactions made during the selected end date are included
      final endOfDay = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59, 999);
      args.add(endOfDay.toIso8601String());
    }
    if (userId != null && userId != 0) {
      where += ' AND userId = ?';
      args.add(userId);
    }
    if (status != null) {
      where += ' AND status = ?';
      args.add(status);
    }
    if (till != null && till != 0) {
      where += ' AND till = ?';
      args.add(till);
    }

    final maps = await db.query('transactions',
        where: where, whereArgs: args, orderBy: 'date DESC');
    return maps.map((map) => models.Transaction.fromMap(map)).toList();
  }

  Future<List<models.Transaction>> getHoldOrders() async {
    final db = await database;
    final maps = await db.query('transactions',
        where: "status = 0 AND refNumber != ''",
        orderBy: 'date DESC');
    return maps.map((map) => models.Transaction.fromMap(map)).toList();
  }

  Future<List<models.Transaction>> getCustomerOrders() async {
    final db = await database;
    final maps = await db.query('transactions',
        where: "status = 0 AND customerId != 0 AND refNumber = ''",
        orderBy: 'date DESC');
    return maps.map((map) => models.Transaction.fromMap(map)).toList();
  }

  Future<int> updateTransaction(models.Transaction transaction) async {
    final db = await database;
    return await db.update('transactions', transaction.toMap(),
        where: 'id = ?', whereArgs: [transaction.id]);
  }

  Future<int> deleteTransaction(int id) async {
    final db = await database;
    return await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // ======================== SETTINGS ========================

  Future<StoreSettings> getSettings() async {
    final db = await database;
    final maps = await db.query('settings', where: 'id = 1');
    if (maps.isEmpty) return StoreSettings();
    return StoreSettings.fromMap(maps.first);
  }

  Future<void> saveSettings(StoreSettings settings) async {
    final db = await database;
    final existing = await db.query('settings', where: 'id = 1');
    if (existing.isEmpty) {
      await db.insert('settings', settings.toMap());
    } else {
      await db.update('settings', settings.toMap(),
          where: 'id = 1');
    }
  }

  // ======================== RESTOCKS ========================

  Future<int> insertRestock(Restock restock) async {
    final db = await database;
    // Also increment product quantity
    await db.rawUpdate(
      'UPDATE products SET quantity = quantity + ? WHERE id = ?',
      [restock.quantity, restock.productId],
    );
    return await db.insert('restocks', restock.toMap()..remove('id'));
  }

  Future<List<Restock>> getRestocks() async {
    final db = await database;
    final maps = await db.query('restocks', orderBy: 'date DESC');
    return maps.map((map) => Restock.fromMap(map)).toList();
  }

  // ======================== RETURNS ========================

  Future<int> insertReturn(ProductReturn ret) async {
    final db = await database;
    // Increment product quantity on return
    await db.rawUpdate(
      'UPDATE products SET quantity = quantity + ? WHERE id = ?',
      [ret.quantity, ret.productId],
    );
    return await db.insert('returns', ret.toMap()..remove('id'));
  }

  Future<List<ProductReturn>> getReturns() async {
    final db = await database;
    final maps = await db.query('returns', orderBy: 'date DESC');
    return maps.map((map) => ProductReturn.fromMap(map)).toList();
  }
}
