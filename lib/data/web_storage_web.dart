import 'dart:convert';

import 'package:web/web.dart' as web;

import '../models/product.dart';
import 'product_dao.dart';

class WebProductStorage {
  static const String _storageKey = 'ProductTable';

  List<Product> _readAll() {
    final raw = web.window.localStorage.getItem(_storageKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    final list = decoded
        .map((item) => Product.fromMap(Map<String, dynamic>.from(item as Map)))
        .toList();
    list.sort(
      (a, b) =>
          a.productName.toLowerCase().compareTo(b.productName.toLowerCase()),
    );
    return list;
  }

  void _writeAll(List<Product> products) {
    final encoded = jsonEncode(products.map((p) => p.toMap()).toList());
    web.window.localStorage.setItem(_storageKey, encoded);
  }

  Future<List<Product>> getAllProducts() async => _readAll();

  Future<Product?> getProductByBarcode(String barcodeNo) async {
    final trimmed = barcodeNo.trim();
    if (trimmed.isEmpty) return null;
    for (final p in _readAll()) {
      if (p.barcodeNo == trimmed) return p;
    }
    return null;
  }

  Future<void> insertProduct(Product product) async {
    final list = _readAll();
    if (list.any((p) => p.barcodeNo == product.barcodeNo)) {
      throw DuplicateBarcodeException(product.barcodeNo);
    }
    list.add(product);
    _writeAll(list);
  }

  Future<int> updateProduct(Product product) async {
    final list = _readAll();
    final idx = list.indexWhere((p) => p.barcodeNo == product.barcodeNo);
    if (idx == -1) return 0;
    list[idx] = product;
    _writeAll(list);
    return 1;
  }

  Future<int> deleteProduct(String barcodeNo) async {
    final list = _readAll();
    final before = list.length;
    list.removeWhere((p) => p.barcodeNo == barcodeNo);
    if (list.length == before) return 0;
    _writeAll(list);
    return 1;
  }
}
