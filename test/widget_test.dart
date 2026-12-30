import 'dart:io';

import 'package:barcode_product_app/data/database_helper.dart';
import 'package:barcode_product_app/data/product_dao.dart';
import 'package:barcode_product_app/models/product.dart';
import 'package:barcode_product_app/providers/product_provider.dart';
import 'package:barcode_product_app/screens/main_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('ProductDao SQLite CRUD & Persistence', () {
    late Directory tempDir;
    late String dbPath;
    late DatabaseHelper dbHelper;
    late ProductDao dao;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('hw4_dao_test_');
      dbPath = p.join(tempDir.path, 'test_products.db');
      dbHelper = DatabaseHelper(customPath: dbPath);
      dao = ProductDao(dbHelper: dbHelper);
    });

    tearDown(() async {
      await dbHelper.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('inserts, queries, updates, deletes, and persists across reopen', () async {
      const p1 = Product(
        barcodeNo: '8690001',
        productName: 'Wireless Mouse',
        category: 'Electronics',
        unitPrice: 100.0,
        taxRate: 20,
        price: 120.0,
        stockInfo: 15,
      );
      const p2 = Product(
        barcodeNo: '8690002',
        productName: 'Notebook',
        category: 'Stationery',
        unitPrice: 25.0,
        taxRate: 10,
        price: 27.5,
        stockInfo: null, // Nullable StockInfo
      );

      await dao.insertProduct(p1);
      await dao.insertProduct(p2);

      final all = await dao.getAllProducts();
      expect(all.length, 2);

      final found = await dao.getProductByBarcode('8690002');
      expect(found, isNotNull);
      expect(found!.stockInfo, isNull);
      expect(found.productName, 'Notebook');

      // Duplicate barcode prevention
      expect(
        () => dao.insertProduct(p1),
        throwsA(isA<DuplicateBarcodeException>()),
      );

      // Update product
      final updatedP1 = p1.copyWith(productName: 'Gaming Mouse', stockInfo: 8);
      await dao.updateProduct(updatedP1);
      final afterUpdate = await dao.getProductByBarcode('8690001');
      expect(afterUpdate?.productName, 'Gaming Mouse');
      expect(afterUpdate?.stockInfo, 8);

      // Reopen DB to verify persistence
      await dbHelper.close();
      final reopenedHelper = DatabaseHelper(customPath: dbPath);
      final reopenedDao = ProductDao(dbHelper: reopenedHelper);
      final persisted = await reopenedDao.getAllProducts();
      expect(persisted.length, 2);
      expect(
        persisted.firstWhere((p) => p.barcodeNo == '8690001').productName,
        'Gaming Mouse',
      );
      await reopenedHelper.close();

      // Delete product
      await dao.deleteProduct('8690002');
      expect(await dao.getProductByBarcode('8690002'), isNull);
      expect((await dao.getAllProducts()).length, 1);
    });
  });

  group('UI CRUD & Validation Flow', () {
    late _InMemoryProductDao dao;

    setUp(() {
      dao = _InMemoryProductDao();
    });

    Widget createTestApp() {
      return ChangeNotifierProvider(
        create: (_) => ProductProvider(dao: dao),
        child: MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: const MainScreen(),
        ),
      );
    }

    testWidgets('search not found -> add with validation -> edit -> delete',
        (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      expect(find.text('No products in database yet.'), findsOneWidget);

      // 1. Search for missing barcode -> shows prompt dialog
      await tester.enterText(
        find.widgetWithText(TextField, 'Barcode Number'),
        '123456789',
      );
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();

      expect(
        find.text('Product not found. Would you like to add a new product?'),
        findsOneWidget,
      );

      // Tap Add Product on dialog -> opens form with prefilled barcode
      await tester.tap(find.text('Add Product').last);
      await tester.pumpAndSettle();

      expect(find.text('Add Product'), findsOneWidget);

      // 2. Test empty fields & negative stock validation
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Stock Info (Optional)'),
        '-5',
      );
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Product name is required'), findsOneWidget);
      expect(find.text('Stock cannot be negative'), findsOneWidget);

      // Fill valid values (leaving stock empty to test nullable StockInfo)
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Product Name *'),
        'Mechanical Keyboard',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Category *'),
        'Peripherals',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Unit Price *'),
        '50',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Tax Rate (%) *'),
        '20',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Stock Info (Optional)'),
        '',
      );
      await tester.pumpAndSettle();

      // Auto-calculated price should be 60.00
      expect(find.text('60.00'), findsOneWidget);

      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Back on MainScreen, product is shown and highlighted
      expect(find.text('Mechanical Keyboard'), findsOneWidget);

      // 3. Edit the product
      await tester.ensureVisible(find.text('Edit').first);
      await tester.tap(find.text('Edit').first);
      await tester.pumpAndSettle();
      expect(find.text('Edit Product'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Product Name *'),
        'Mechanical Keyboard Pro',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Stock Info (Optional)'),
        '12',
      );
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Mechanical Keyboard Pro'), findsOneWidget);

      // 4. Delete requires confirmation dialog
      await tester.ensureVisible(find.text('Delete').first);
      await tester.tap(find.text('Delete').first);
      await tester.pumpAndSettle();
      expect(find.text('Delete Product'), findsOneWidget);

      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();

      expect(find.text('Mechanical Keyboard Pro'), findsNothing);
      expect(find.text('No products in database yet.'), findsOneWidget);
    });
  });
}

class _InMemoryProductDao extends ProductDao {
  final Map<String, Product> _store = {};

  @override
  Future<List<Product>> getAllProducts() async {
    final list = _store.values.toList()
      ..sort(
        (a, b) =>
            a.productName.toLowerCase().compareTo(b.productName.toLowerCase()),
      );
    return list;
  }

  @override
  Future<Product?> getProductByBarcode(String barcodeNo) async {
    return _store[barcodeNo.trim()];
  }

  @override
  Future<void> insertProduct(Product product) async {
    if (_store.containsKey(product.barcodeNo)) {
      throw DuplicateBarcodeException(product.barcodeNo);
    }
    _store[product.barcodeNo] = product;
  }

  @override
  Future<int> updateProduct(Product product) async {
    if (!_store.containsKey(product.barcodeNo)) return 0;
    _store[product.barcodeNo] = product;
    return 1;
  }

  @override
  Future<int> deleteProduct(String barcodeNo) async {
    return _store.remove(barcodeNo) != null ? 1 : 0;
  }
}
