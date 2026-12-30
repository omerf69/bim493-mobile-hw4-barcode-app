import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/product_dao.dart';
import '../models/product.dart';
import '../providers/product_provider.dart';

class ProductFormScreen extends StatefulWidget {
  final Product? existingProduct;
  final String? initialBarcode;

  const ProductFormScreen({
    super.key,
    this.existingProduct,
    this.initialBarcode,
  });

  bool get isEditing => existingProduct != null;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _barcodeController;
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _unitPriceController;
  late final TextEditingController _taxRateController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;

  bool _isSaving = false;
  bool _priceManuallyEdited = false;

  @override
  void initState() {
    super.initState();
    final p = widget.existingProduct;
    _barcodeController = TextEditingController(
      text: p?.barcodeNo ?? widget.initialBarcode ?? '',
    );
    _nameController = TextEditingController(text: p?.productName ?? '');
    _categoryController = TextEditingController(text: p?.category ?? '');
    _unitPriceController = TextEditingController(
      text: p != null ? p.unitPrice.toStringAsFixed(2) : '',
    );
    _taxRateController = TextEditingController(
      text: p != null ? p.taxRate.toString() : '',
    );
    _priceController = TextEditingController(
      text: p != null ? p.price.toStringAsFixed(2) : '',
    );
    _stockController = TextEditingController(
      text: p?.stockInfo != null ? p!.stockInfo.toString() : '',
    );

    if (widget.isEditing) {
      _priceManuallyEdited = true;
    }
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _nameController.dispose();
    _categoryController.dispose();
    _unitPriceController.dispose();
    _taxRateController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  void _recalculatePriceIfNeeded() {
    if (_priceManuallyEdited) return;
    final unitPrice = double.tryParse(_unitPriceController.text.trim());
    final taxRate = int.tryParse(_taxRateController.text.trim());
    if (unitPrice != null && unitPrice >= 0 && taxRate != null && taxRate >= 0) {
      final calculated = unitPrice * (1 + taxRate / 100.0);
      _priceController.text = calculated.toStringAsFixed(2);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final stockText = _stockController.text.trim();
    final product = Product(
      barcodeNo: _barcodeController.text.trim(),
      productName: _nameController.text.trim(),
      category: _categoryController.text.trim(),
      unitPrice: double.parse(_unitPriceController.text.trim()),
      taxRate: int.parse(_taxRateController.text.trim()),
      price: double.parse(_priceController.text.trim()),
      stockInfo: stockText.isEmpty ? null : int.parse(stockText),
    );

    final provider = context.read<ProductProvider>();

    try {
      if (widget.isEditing) {
        await provider.updateProduct(product);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Product "${product.productName}" updated.'),
            backgroundColor: Colors.green.shade700,
          ),
        );
      } else {
        await provider.addProduct(product);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Product "${product.productName}" added.'),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
      Navigator.of(context).pop(true);
    } on DuplicateBarcodeException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save product: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isEditing ? 'Edit Product' : 'Add Product';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _barcodeController,
                          enabled: !widget.isEditing,
                          decoration: InputDecoration(
                            labelText: 'Barcode No *',
                            hintText: 'e.g. 8690123456789',
                            prefixIcon: const Icon(Icons.qr_code),
                            border: const OutlineInputBorder(),
                            helperText: widget.isEditing
                                ? 'Barcode cannot be changed when editing'
                                : null,
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Barcode number is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Product Name *',
                            hintText: 'e.g. Wireless Mouse',
                            prefixIcon: Icon(Icons.inventory_2_outlined),
                            border: OutlineInputBorder(),
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Product name is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _categoryController,
                          decoration: const InputDecoration(
                            labelText: 'Category *',
                            hintText: 'e.g. Electronics',
                            prefixIcon: Icon(Icons.category_outlined),
                            border: OutlineInputBorder(),
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Category is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _unitPriceController,
                                decoration: const InputDecoration(
                                  labelText: 'Unit Price *',
                                  hintText: '0.00',
                                  prefixIcon: Icon(Icons.attach_money),
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                textInputAction: TextInputAction.next,
                                onChanged: (_) => _recalculatePriceIfNeeded(),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Unit price is required';
                                  }
                                  final parsed = double.tryParse(value.trim());
                                  if (parsed == null) {
                                    return 'Enter a valid number';
                                  }
                                  if (parsed < 0) {
                                    return 'Cannot be negative';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _taxRateController,
                                decoration: const InputDecoration(
                                  labelText: 'Tax Rate (%) *',
                                  hintText: '20',
                                  prefixIcon: Icon(Icons.percent),
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.next,
                                onChanged: (_) => _recalculatePriceIfNeeded(),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Tax rate is required';
                                  }
                                  final parsed = int.tryParse(value.trim());
                                  if (parsed == null) {
                                    return 'Enter a whole number';
                                  }
                                  if (parsed < 0) {
                                    return 'Cannot be negative';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _priceController,
                          decoration: InputDecoration(
                            labelText: 'Final Price *',
                            hintText: '0.00',
                            prefixIcon: const Icon(Icons.sell_outlined),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              tooltip: 'Calculate from Unit Price & Tax Rate',
                              icon: const Icon(Icons.calculate_outlined),
                              onPressed: () {
                                setState(() {
                                  _priceManuallyEdited = false;
                                  _recalculatePriceIfNeeded();
                                });
                              },
                            ),
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => _priceManuallyEdited = true,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Price is required';
                            }
                            final parsed = double.tryParse(value.trim());
                            if (parsed == null) {
                              return 'Enter a valid number';
                            }
                            if (parsed < 0) {
                              return 'Price cannot be negative';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _stockController,
                          decoration: const InputDecoration(
                            labelText: 'Stock Info (Optional)',
                            hintText: 'Leave empty if not tracked',
                            prefixIcon: Icon(Icons.warehouse_outlined),
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return null; // StockInfo is nullable
                            }
                            final parsed = int.tryParse(value.trim());
                            if (parsed == null) {
                              return 'Enter a valid integer';
                            }
                            if (parsed < 0) {
                              return 'Stock cannot be negative';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              onPressed: _isSaving
                                  ? null
                                  : () => Navigator.of(context).pop(false),
                              child: const Text('Cancel'),
                            ),
                            const SizedBox(width: 12),
                            FilledButton.icon(
                              onPressed: _isSaving ? null : _save,
                              icon: _isSaving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.save),
                              label: const Text('Save'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
