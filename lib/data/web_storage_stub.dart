import '../models/product.dart';

class WebProductStorage {
  Future<List<Product>> getAllProducts() async => [];

  Future<Product?> getProductByBarcode(String barcodeNo) async => null;

  Future<void> insertProduct(Product product) async {}

  Future<int> updateProduct(Product product) async => 0;

  Future<int> deleteProduct(String barcodeNo) async => 0;
}
