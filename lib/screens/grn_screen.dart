import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../models/grn.dart';
import '../models/grn_item.dart';
import '../models/supplier.dart';
import '../services/database_service.dart';
import '../providers/data_refresh_provider.dart';
import '../services/sync_helper.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_title.dart';
import '../widgets/app_data_table.dart';
import '../widgets/primary_button.dart';

class GrnScreen extends ConsumerStatefulWidget {
  const GrnScreen({super.key});

  @override
  ConsumerState<GrnScreen> createState() => _GrnScreenState();
}

class _GrnScreenState extends ConsumerState<GrnScreen> {
  String? _selectedSupplierId;
  final List<GrnItemInput> _items = [];
  final TextEditingController _notesController = TextEditingController();
  final Map<int, TextEditingController> _qtyControllers = {};
  final Map<int, TextEditingController> _costPriceControllers = {};
  bool _updateCostPrice = true;

  @override
  void dispose() {
    _notesController.dispose();
    for (final controller in _qtyControllers.values) {
      controller.dispose();
    }
    for (final controller in _costPriceControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final suppliers = DatabaseService.suppliers.values.toList();
    final canPop = Navigator.canPop(context);

    Widget content = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSectionTitle(title: 'Goods Received Note (GRN)'),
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
                      _selectedSupplierId = supplier.id;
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
                        labelText: 'Supplier *',
                      ),
                      onSubmitted: (_) => onFieldSubmitted(),
                      onChanged: (_) {
                        if (controller.text.isEmpty) {
                          setState(() {
                            _selectedSupplierId = null;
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
                            itemBuilder:
                                (BuildContext context, int index) {
                              final Supplier supplier =
                                  options.elementAt(index);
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
                TextField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Update Product Cost Price'),
                  subtitle: const Text(
                    'If checked, product cost price will be updated with the GRN cost price',
                  ),
                  value: _updateCostPrice,
                  onChanged: (value) {
                    setState(() {
                      _updateCostPrice = value ?? true;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Items Section
          Expanded(
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const AppSectionTitle(title: 'Items'),
                      PrimaryButton(
                        label: 'Add Item',
                        icon: Icons.add,
                        width: 140,
                        onPressed: _addItem,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _items.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.inventory_2_outlined,
                                  size: 64,
                                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No items added',
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                                      ),
                                ),
                              ],
                            ),
                          )
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: AppDataTable(
                              columns: const [
                                DataColumn(label: Text('Product')),
                                DataColumn(label: Text('Qty'), numeric: true),
                                DataColumn(label: Text('Cost Price'), numeric: true),
                                DataColumn(label: SizedBox(width: 80, child: Text('Actions'))),
                              ],
                              rows: _items.asMap().entries.map((entry) {
                                final index = entry.key;
                                final item = entry.value;
                                final product =
                                    DatabaseService.products.get(item.productId);
                                return DataRow(
                                  cells: [
                                    DataCell(
                                      SizedBox(
                                        width: 200,
                                        child: Text(
                                          product?.name ?? 'Unknown',
                                          style: Theme.of(context).textTheme.bodyMedium,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 100,
                                        child: TextField(
                                          key: ValueKey('qty_$index'),
                                          decoration: const InputDecoration(
                                            isDense: true,
                                          ),
                                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                          controller: _qtyControllers[index] ??=
                                              TextEditingController(
                                            text: item.qty.toStringAsFixed(2),
                                          ),
                                          onChanged: (value) {
                                            setState(() {
                                              item.qty = double.tryParse(value) ?? 0;
                                            });
                                          },
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 120,
                                        child: TextField(
                                          key: ValueKey('cost_$index'),
                                          decoration: const InputDecoration(
                                            isDense: true,
                                          ),
                                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                          controller: _costPriceControllers[index] ??=
                                              TextEditingController(
                                            text: item.costPrice.toStringAsFixed(2),
                                          ),
                                          onChanged: (value) {
                                            setState(() {
                                              item.costPrice =
                                                  double.tryParse(value) ?? 0;
                                            });
                                          },
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline, size: 20),
                                        color: Colors.red,
                                        onPressed: () {
                                          setState(() {
                                            _qtyControllers[index]?.dispose();
                                            _costPriceControllers[index]?.dispose();
                                            _qtyControllers.remove(index);
                                            _costPriceControllers.remove(index);
                                            _items.removeAt(index);
                                          });
                                        },
                                        tooltip: 'Remove',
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
          const SizedBox(height: 24),
          // Save Button
          PrimaryButton(
            label: 'Save GRN',
            icon: Icons.save,
            onPressed: _saveGrn,
          ),
        ],
      ),
    );
    
    if (canPop) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
            color: Theme.of(context).colorScheme.onSurface,
          ),
          title: Text(
            'New GRN',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        body: content,
      );
    }
    
    return content;
  }

  void _addItem() {
    showDialog(
      context: context,
      builder: (context) => _ProductSelectorDialog(
        onSelect: (productId) {
          setState(() {
            final index = _items.length;
            final product = DatabaseService.products.get(productId);
            _items.add(GrnItemInput(
              productId: productId,
              qty: 0,
              costPrice: product?.cost ?? 0,
            ));
            _qtyControllers[index] = TextEditingController(text: '0');
            _costPriceControllers[index] = TextEditingController(
              text: (product?.cost ?? 0).toStringAsFixed(2),
            );
          });
        },
      ),
    );
  }

  Future<void> _saveGrn() async {
    if (_selectedSupplierId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a supplier'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one item'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final invalidItems = _items.where((item) => item.qty <= 0).toList();
    if (invalidItems.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All items must have quantity greater than 0'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final now = DateTime.now();
    final grnItems = _items.map((item) {
      return GrnItem(
        productId: item.productId,
        qty: item.qty,
        costPrice: item.costPrice,
      );
    }).toList();

    final grn = Grn(
      id: const Uuid().v4(),
      supplierId: _selectedSupplierId!,
      date: now,
      items: grnItems,
      notes: _notesController.text.isEmpty ? null : _notesController.text,
      createdAt: now,
      updatedAt: now,
      synced: false,
    );

    await DatabaseService.grn.put(grn.id, grn);

    for (final item in grnItems) {
      final product = DatabaseService.products.get(item.productId);
      if (product != null) {
        final updatedProduct = product.copyWith(
          stockQty: product.stockQty + item.qty,
          updatedAt: now,
        );

        final finalProduct = _updateCostPrice
            ? updatedProduct.copyWith(cost: item.costPrice)
            : updatedProduct;

        await DatabaseService.products.put(product.id, finalProduct);
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'GRN saved successfully. Stock updated for ${grnItems.length} item(s).',
          ),
          backgroundColor: Colors.green,
        ),
      );
      
      setState(() {
        _selectedSupplierId = null;
        _items.clear();
        _notesController.clear();
        for (final controller in _qtyControllers.values) {
          controller.dispose();
        }
        for (final controller in _costPriceControllers.values) {
          controller.dispose();
        }
        _qtyControllers.clear();
        _costPriceControllers.clear();
      });

      refreshData(ref);
      SyncHelper.triggerSync();
    }
  }
}

class GrnItemInput {
  String productId;
  double qty;
  double costPrice;

  GrnItemInput({
    required this.productId,
    required this.qty,
    required this.costPrice,
  });
}

class _ProductSelectorDialog extends StatefulWidget {
  final Function(String) onSelect;

  const _ProductSelectorDialog({required this.onSelect});

  @override
  State<_ProductSelectorDialog> createState() => _ProductSelectorDialogState();
}

class _ProductSelectorDialogState extends State<_ProductSelectorDialog> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allProducts = DatabaseService.products.values
        .where((p) => p.isActive)
        .toList();

    final query = _searchController.text.toLowerCase();
    final products = query.isEmpty
        ? allProducts
        : allProducts.where((p) {
            return p.name.toLowerCase().contains(query) ||
                (p.barcode?.toLowerCase().contains(query) ?? false);
          }).toList();

    return Dialog(
      child: Container(
        width: 600,
        height: 500,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Product',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Search by name or barcode',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: products.isEmpty
                  ? Center(
                      child: Text(
                        'No active products found',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                            ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: products.length,
                      itemBuilder: (context, index) {
                        final product = products[index];
                        return ListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          title: Text(
                            product.name,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          subtitle: Text(
                            'Stock: ${product.stockQty.toStringAsFixed(0)} | Price: ${NumberFormat.currency(symbol: 'Rs. ').format(product.price)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          onTap: () {
                            widget.onSelect(product.id);
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
