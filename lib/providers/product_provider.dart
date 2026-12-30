import 'package:flutter/foundation.dart';

import '../data/product_dao.dart';
import '../models/product.dart';

class ProductProvider extends ChangeNotifier {
  final ProductDao _dao;

  ProductProvider({ProductDao? dao}) : _dao = dao ?? ProductDao();

  List<Product> _products = [];
  bool _isLoading = false;
  String? _highlightedBarcode;
  String? _errorMessage;

  List<Product> get products => List.unmodifiable(_products);
  bool get isLoading => _isLoading;
  String? get highlightedBarcode => _highlightedBarcode;
  String? get errorMessage => _errorMessage;

  Product? get highlightedProduct {
    if (_highlightedBarcode == null) return null;
    for (final product in _products) {
      if (product.barcodeNo == _highlightedBarcode) {
        return product;
      }
    }
    return null;
  }

  Future<void> loadProducts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _products = await _dao.getAllProducts();
    } catch (e) {
      _errorMessage = 'Failed to load products: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Product?> searchByBarcode(String barcode) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    final found = await _dao.getProductByBarcode(trimmed);
    if (found != null) {
      _highlightedBarcode = found.barcodeNo;
      // Ensure local list is up to date
      if (!_products.any((p) => p.barcodeNo == found.barcodeNo)) {
        _products = await _dao.getAllProducts();
      }
      notifyListeners();
      return found;
    } else {
      _highlightedBarcode = null;
      notifyListeners();
      return null;
    }
  }

  void clearHighlight() {
    if (_highlightedBarcode != null) {
      _highlightedBarcode = null;
      notifyListeners();
    }
  }

  Future<void> addProduct(Product product) async {
    await _dao.insertProduct(product);
    _products = await _dao.getAllProducts();
    _highlightedBarcode = product.barcodeNo;
    notifyListeners();
  }

  Future<void> updateProduct(Product product) async {
    await _dao.updateProduct(product);
    _products = await _dao.getAllProducts();
    _highlightedBarcode = product.barcodeNo;
    notifyListeners();
  }

  Future<void> deleteProduct(String barcodeNo) async {
    await _dao.deleteProduct(barcodeNo);
    if (_highlightedBarcode == barcodeNo) {
      _highlightedBarcode = null;
    }
    _products = await _dao.getAllProducts();
    notifyListeners();
  }
}
