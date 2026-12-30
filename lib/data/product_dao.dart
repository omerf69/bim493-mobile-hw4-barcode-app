import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../models/product.dart';
import 'database_helper.dart';
import 'web_storage_stub.dart'
    if (dart.library.js_interop) 'web_storage_web.dart';

class DuplicateBarcodeException implements Exception {
  final String barcodeNo;
  DuplicateBarcodeException(this.barcodeNo);

  @override
  String toString() => 'A product with barcode "$barcodeNo" already exists.';
}

class ProductDao {
  final DatabaseHelper _dbHelper;
  final WebProductStorage _webStorage = WebProductStorage();

  ProductDao({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper();

  Future<List<Product>> getAllProducts() async {
    if (kIsWeb) {
      return _webStorage.getAllProducts();
    }
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseHelper.tableName,
      orderBy: 'ProductName COLLATE NOCASE ASC',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<Product?> getProductByBarcode(String barcodeNo) async {
    if (kIsWeb) {
      return _webStorage.getProductByBarcode(barcodeNo);
    }
    final db = await _dbHelper.database;
    final trimmed = barcodeNo.trim();
    if (trimmed.isEmpty) return null;

    final rows = await db.query(
      DatabaseHelper.tableName,
      where: 'BarcodeNo = ?',
      whereArgs: [trimmed],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
  }

  Future<void> insertProduct(Product product) async {
    if (kIsWeb) {
      return _webStorage.insertProduct(product);
    }
    final db = await _dbHelper.database;
    final existing = await getProductByBarcode(product.barcodeNo);
    if (existing != null) {
      throw DuplicateBarcodeException(product.barcodeNo);
    }

    await db.insert(
      DatabaseHelper.tableName,
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<int> updateProduct(Product product) async {
    if (kIsWeb) {
      return _webStorage.updateProduct(product);
    }
    final db = await _dbHelper.database;
    return db.update(
      DatabaseHelper.tableName,
      product.toMap(),
      where: 'BarcodeNo = ?',
      whereArgs: [product.barcodeNo],
    );
  }

  Future<int> deleteProduct(String barcodeNo) async {
    if (kIsWeb) {
      return _webStorage.deleteProduct(barcodeNo);
    }
    final db = await _dbHelper.database;
    return db.delete(
      DatabaseHelper.tableName,
      where: 'BarcodeNo = ?',
      whereArgs: [barcodeNo],
    );
  }
}
