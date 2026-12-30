import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseHelper {
  static const String tableName = 'ProductTable';
  static const String databaseName = 'store_products.db';
  static const int databaseVersion = 1;

  static bool _ffiInitialized = false;

  final String? customPath;
  Database? _database;

  DatabaseHelper({this.customPath});

  static void ensureInitialized() {
    if (_ffiInitialized) return;
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    _ffiInitialized = true;
  }

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    ensureInitialized();
    final String dbPath;
    if (customPath != null) {
      dbPath = customPath!;
    } else {
      final databasesDir = await getDatabasesPath();
      dbPath = p.join(databasesDir, databaseName);
    }

    return openDatabase(
      dbPath,
      version: databaseVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $tableName (
            BarcodeNo TEXT PRIMARY KEY,
            ProductName TEXT NOT NULL,
            Category TEXT NOT NULL,
            UnitPrice REAL NOT NULL,
            TaxRate INTEGER NOT NULL,
            Price REAL NOT NULL,
            StockInfo INTEGER
          )
        ''');
      },
    );
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
