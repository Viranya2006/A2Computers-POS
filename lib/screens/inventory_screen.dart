import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../models/product.dart';
import '../models/supplier.dart';
import '../services/database_service.dart';
import '../providers/data_refresh_provider.dart';
import '../services/sync_helper.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_title.dart';
import '../widgets/app_data_table.dart';
import '../widgets/primary_button.dart';
import 'grn_screen.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  Product? _editingProduct;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(dataRefreshProvider);
    
    final searchTerm = _searchController.text.toLowerCase();
    final products = DatabaseService.products.values.where((p) {
      return searchTerm.isEmpty ||
          p.name.toLowerCase().contains(searchTerm) ||
          (p.barcode?.toLowerCase().contains(searchTerm) ?? false) ||
          (p.category?.toLowerCase().contains(searchTerm) ?? false);
    }).toList();

    final totalInventoryValue = DatabaseService.products.values
        .where((p) => p.isActive)
        .fold<double>(
          0,
          (sum, p) => sum + (p.cost * p.stockQty),
        );

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Panel - Product List
          Expanded(
            flex: 2,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const AppSectionTitle(title: 'Inventory'),
                      PrimaryButton(
                        label: 'New GRN',
                        icon: Icons.add_box,
                        width: 140,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const GrnScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Total Inventory Value
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total Inventory Value:',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          NumberFormat.currency(symbol: 'Rs. ').format(totalInventoryValue),
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      labelText: 'Search Products',
                      hintText: 'Search by name, barcode, or category',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: products.isEmpty
                        ? Center(
                            child: Text(
                              'No products found',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                                  ),
                            ),
                          )
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: AppDataTable(
                              columns: const [
                                DataColumn(label: Text('Barcode')),
                                DataColumn(label: Text('Name')),
                                DataColumn(label: Text('Category')),
                                DataColumn(label: Text('Price'), numeric: true),
                                DataColumn(label: Text('Stock'), numeric: true),
                                DataColumn(label: Text('Reorder Level'), numeric: true),
                                DataColumn(label: Text('Warranty')),
                                DataColumn(label: SizedBox(width: 100, child: Text('Actions'))),
                              ],
                              rows: products.map((product) {
                                final barcodeDisplay = product.barcode != null
                                    ? '${product.barcode}${product.barcodes.isNotEmpty ? ' (+${product.barcodes.length})' : ''}'
                                    : product.barcodes.isNotEmpty
                                        ? '${product.barcodes.length} barcodes'
                                        : '-';
                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Text(
                                        barcodeDisplay,
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        product.name,
                                        style: Theme.of(context).textTheme.bodyMedium,
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        product.category ?? '-',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        NumberFormat.currency(symbol: 'Rs. ').format(product.price),
                                        style: Theme.of(context).textTheme.bodyMedium,
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        product.stockQty.toStringAsFixed(0),
                                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                              color: product.reorderLevel != null &&
                                                      product.stockQty <= product.reorderLevel!
                                                  ? Colors.red
                                                  : null,
                                              fontWeight: product.reorderLevel != null &&
                                                      product.stockQty <= product.reorderLevel!
                                                  ? FontWeight.bold
                                                  : null,
                                            ),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        product.reorderLevel?.toStringAsFixed(0) ?? '-',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        '${product.warrantyMonths} months',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ),
                                    DataCell(
                                      IconButton(
                                        icon: const Icon(Icons.edit, size: 20),
                                        onPressed: () {
                                          setState(() {
                                            _editingProduct = product;
                                          });
                                        },
                                        tooltip: 'Edit',
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Right Panel - Form
          Expanded(
            flex: 1,
            child: AppCard(
              child: _ProductForm(
                product: _editingProduct,
                onSave: (product) {
                  _saveProduct(product);
                  setState(() {
                    _editingProduct = null;
                  });
                },
                onCancel: () {
                  setState(() {
                    _editingProduct = null;
                  });
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _saveProduct(Product product) {
    DatabaseService.products.put(product.id, product);
    SyncHelper.triggerSync();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Product saved'),
        backgroundColor: Colors.green,
      ),
    );
  }
}

class _ProductForm extends StatefulWidget {
  final Product? product;
  final Function(Product) onSave;
  final VoidCallback onCancel;

  const _ProductForm({
    required this.product,
    required this.onSave,
    required this.onCancel,
  });

  @override
  State<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<_ProductForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _barcodeController;
  late TextEditingController _categoryController;
  late TextEditingController _priceController;
  late TextEditingController _costController;
  late TextEditingController _stockQtyController;
  late TextEditingController _warrantyMonthsController;
  late TextEditingController _reorderLevelController;
  String? _supplierId;
  bool _isActive = true;
  List<String> _additionalBarcodes = [];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _barcodeController = TextEditingController();
    _categoryController = TextEditingController();
    _priceController = TextEditingController();
    _costController = TextEditingController();
    _stockQtyController = TextEditingController();
    _warrantyMonthsController = TextEditingController();
    _reorderLevelController = TextEditingController();
    _updateControllers();
  }

  @override
  void didUpdateWidget(_ProductForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product?.id != widget.product?.id) {
      _updateControllers();
    }
  }

  void _updateControllers() {
    _nameController.text = widget.product?.name ?? '';
    _barcodeController.text = widget.product?.barcode ?? '';
    _categoryController.text = widget.product?.category ?? '';
    _priceController.text = widget.product?.price.toString() ?? '';
    _costController.text = widget.product?.cost.toString() ?? '';
    _stockQtyController.text = widget.product?.stockQty.toString() ?? '';
    _warrantyMonthsController.text =
        widget.product?.warrantyMonths.toString() ?? '0';
    _reorderLevelController.text =
        widget.product?.reorderLevel?.toString() ?? '';
    _supplierId = widget.product?.supplierId;
    _isActive = widget.product?.isActive ?? true;
    _additionalBarcodes = List<String>.from(widget.product?.barcodes ?? []);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _barcodeController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    _costController.dispose();
    _stockQtyController.dispose();
    _warrantyMonthsController.dispose();
    _reorderLevelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final suppliers = DatabaseService.suppliers.values.toList();

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.product == null ? 'New Product' : 'Edit Product',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Name *',
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _barcodeController,
                    decoration: InputDecoration(
                      labelText: 'Primary Barcode',
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.qr_code_scanner),
                        onPressed: () {
                          _barcodeController.text =
                              'BC${DateTime.now().millisecondsSinceEpoch}';
                        },
                        tooltip: 'Generate Barcode',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () {
                    if (_barcodeController.text.isNotEmpty &&
                        !_additionalBarcodes.contains(_barcodeController.text)) {
                      setState(() {
                        _additionalBarcodes.add(_barcodeController.text);
                        _barcodeController.clear();
                      });
                    }
                  },
                  tooltip: 'Add to Multiple Barcodes',
                ),
              ],
            ),
            if (_additionalBarcodes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Additional Barcodes:',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Wrap(
                spacing: 8,
                children: _additionalBarcodes.map((bc) {
                  return Chip(
                    label: Text(bc),
                    onDeleted: () {
                      setState(() {
                        _additionalBarcodes.remove(bc);
                      });
                    },
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _categoryController,
              decoration: const InputDecoration(
                labelText: 'Category',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _priceController,
                    decoration: const InputDecoration(
                      labelText: 'Price *',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Invalid number';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _costController,
                    decoration: const InputDecoration(
                      labelText: 'Cost *',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Invalid number';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _stockQtyController,
                    decoration: const InputDecoration(
                      labelText: 'Stock Qty *',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Invalid number';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _warrantyMonthsController,
                    decoration: const InputDecoration(
                      labelText: 'Warranty (months)',
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _reorderLevelController,
              decoration: const InputDecoration(
                labelText: 'Reorder Level',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 16),
            Autocomplete<Supplier>(
              optionsBuilder: (TextEditingValue textEditingValue) {
                final query = textEditingValue.text.toLowerCase();
                if (query.isEmpty) {
                  return suppliers;
                }
                return suppliers.where((Supplier supplier) =>
                    supplier.name.toLowerCase().contains(query));
              },
              displayStringForOption: (Supplier supplier) => supplier.name,
              onSelected: (Supplier supplier) {
                setState(() {
                  _supplierId = supplier.id;
                });
              },
              fieldViewBuilder: (
                BuildContext context,
                TextEditingController controller,
                FocusNode focusNode,
                VoidCallback onFieldSubmitted,
              ) {
                return TextField(
                  controller: controller,
                  focusNode: focusNode,
                  decoration: const InputDecoration(
                    labelText: 'Supplier',
                  ),
                  onSubmitted: (_) => onFieldSubmitted(),
                  onChanged: (_) {
                    if (controller.text.isEmpty) {
                      setState(() {
                        _supplierId = null;
                      });
                    }
                  },
                );
              },
              optionsViewBuilder: (
                BuildContext context,
                AutocompleteOnSelected<Supplier> onSelected,
                Iterable<Supplier> options,
              ) {
                return Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(8),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                          maxHeight: 300, maxWidth: 400),
                      child: ListView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        itemCount: options.length,
                        itemBuilder: (BuildContext context, int index) {
                          final Supplier supplier = options.elementAt(index);
                          return ListTile(
                            title: Text(supplier.name),
                            onTap: () => onSelected(supplier),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active'),
              value: _isActive,
              onChanged: (value) {
                setState(() {
                  _isActive = value ?? true;
                });
              },
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: 'Save',
                    icon: Icons.save,
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        final now = DateTime.now();
                        final product = Product(
                          id: widget.product?.id ?? const Uuid().v4(),
                          name: _nameController.text,
                          barcode: _barcodeController.text.isEmpty
                              ? null
                              : _barcodeController.text,
                          barcodes: _additionalBarcodes,
                          category: _categoryController.text.isEmpty
                              ? null
                              : _categoryController.text,
                          price: double.parse(_priceController.text),
                          cost: double.parse(_costController.text),
                          stockQty: double.parse(_stockQtyController.text),
                          warrantyMonths:
                              int.tryParse(_warrantyMonthsController.text) ?? 0,
                          supplierId: _supplierId,
                          reorderLevel: _reorderLevelController.text.isEmpty
                              ? null
                              : double.tryParse(_reorderLevelController.text),
                          isActive: _isActive,
                          createdAt: widget.product?.createdAt ?? now,
                          updatedAt: now,
                          synced: widget.product?.synced ?? false,
                        );
                        widget.onSave(product);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.onCancel,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
