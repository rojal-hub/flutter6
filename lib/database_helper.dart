import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'product.dart';

class DatabaseHelper {
  static Database? _database;
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  DatabaseHelper._privateConstructor();

  // In-memory fallback for web, where sqflite is not available.
  final List<Product> _inMemoryProducts = <Product>[];

  Future<Database> get database async {
    // On web, sqflite is not supported; callers should use the
    // web fallback methods (getProducts/insertProduct) which don't
    // rely on this database getter. We keep this getter for native
    // platforms where sqflite is available.
    if (kIsWeb) {
      throw StateError('Database is not available on web.');
    }

    if (_database != null) return _database!;
    _database = await initDatabase();
    return _database!;
  }

  Future<Database> initDatabase() async {
    String path = join(await getDatabasesPath(), 'inventory.db');
    print('Database Path: $path'); // Debug print
    return await openDatabase(
      path,
      version: 1,
      onCreate: (Database db, int version) async {
        print('Creating database table'); // Debug print
        await db.execute('''
          CREATE TABLE products(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT,
            quantity INTEGER,
            price REAL
          )
        ''');
      },
    );
  }

  Future<void> insertProduct(Product product) async {
    try {
      if (kIsWeb) {
        // Simple in-memory insert for web builds so the UI can work
        // without a native database implementation.
        final nextId = (_inMemoryProducts.isEmpty) ? 1 : (_inMemoryProducts.last.id ?? _inMemoryProducts.length) + 1;
        final stored = Product(
          id: nextId,
          name: product.name,
          quantity: product.quantity,
          price: product.price,
        );
        _inMemoryProducts.add(stored);
        print('Product inserted in-memory (web): ${stored.toMap()}');
        return;
      }

      final db = await database;
      await db.insert('products', product.toMap());
      print('Product inserted successfully: ${product.toMap()}'); // Debug print
    } catch (e) {
      print('Error inserting product: $e'); // Debug print
      rethrow;
    }
  }

  Future<List<Product>> getProducts() async {
    try {
      if (kIsWeb) {
        print('Returning ${_inMemoryProducts.length} in-memory products (web)');
        return List<Product>.from(_inMemoryProducts);
      }

      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query('products');
      print('Retrieved ${maps.length} products'); // Debug print
      return List.generate(maps.length, (i) => Product.fromMap(maps[i]));
    } catch (e) {
      print('Error getting products: $e'); // Debug print
      return [];
    }
  }
}