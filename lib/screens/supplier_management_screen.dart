import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/supplier.dart';
import '../services/database_service.dart';
import '../services/sync_helper.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_title.dart';
import '../widgets/app_data_table.dart';
import '../widgets/primary_button.dart';

class SupplierManagementScreen extends StatefulWidget {
  const SupplierManagementScreen({super.key});

  @override
  State<SupplierManagementScreen> createState() =>
      _SupplierManagementScreenState();
}

class _SupplierManagementScreenState extends State<SupplierManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  Supplier? _editingSupplier;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchTerm = _searchController.text.toLowerCase();
    final suppliers = DatabaseService.suppliers.values.where((s) {
      return searchTerm.isEmpty ||
          s.name.toLowerCase().contains(searchTerm);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Panel - Supplier List
          Expanded(
            flex: 2,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const AppSectionTitle(title: 'Suppliers'),
                      PrimaryButton(
                        label: 'Add Supplier',
                        icon: Icons.add,
                        width: 160,
                        onPressed: () {
                          setState(() {
                            _editingSupplier = null;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      labelText: 'Search Suppliers',
                      hintText: 'Search by supplier name',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: suppliers.isEmpty
                        ? Center(
                            child: Text(
                              'No suppliers found',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                                  ),
                            ),
                          )
                        : AppDataTable(
                            columns: const [
                              DataColumn(label: Text('Name')),
                              DataColumn(label: Text('Phone')),
                              DataColumn(label: Text('Address')),
                              DataColumn(label: Text('Email')),
                              DataColumn(label: SizedBox(width: 100, child: Text('Actions'))),
                            ],
                            rows: suppliers.map((supplier) {
                              return DataRow(
                                cells: [
                                  DataCell(
                                    Text(
                                      supplier.name,
                                      style: Theme.of(context).textTheme.bodyMedium,
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      supplier.phone ?? '-',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ),
                                  DataCell(
                                    SizedBox(
                                      width: 150,
                                      child: Text(
                                        supplier.address ?? '-',
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      supplier.email ?? '-',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ),
                                  DataCell(
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.edit, size: 20),
                                          onPressed: () {
                                            setState(() {
                                              _editingSupplier = supplier;
                                            });
                                          },
                                          tooltip: 'Edit',
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete, size: 20),
                                          color: Colors.red,
                                          onPressed: () => _deleteSupplier(supplier),
                                          tooltip: 'Delete',
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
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
              child: _SupplierForm(
                supplier: _editingSupplier,
                onSave: (supplier) {
                  _saveSupplier(supplier);
                  setState(() {
                    _editingSupplier = null;
                  });
                },
                onCancel: () {
                  setState(() {
                    _editingSupplier = null;
                  });
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _saveSupplier(Supplier supplier) {
    DatabaseService.suppliers.put(supplier.id, supplier);
    SyncHelper.triggerSync();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Supplier saved'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _deleteSupplier(Supplier supplier) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Supplier'),
        content: Text('Delete ${supplier.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              DatabaseService.suppliers.delete(supplier.id);
              Navigator.pop(context);
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Supplier deleted'),
                  backgroundColor: Colors.orange,
                ),
              );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _SupplierForm extends StatefulWidget {
  final Supplier? supplier;
  final Function(Supplier) onSave;
  final VoidCallback onCancel;

  const _SupplierForm({
    required this.supplier,
    required this.onSave,
    required this.onCancel,
  });

  @override
  State<_SupplierForm> createState() => _SupplierFormState();
}

class _SupplierFormState extends State<_SupplierForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _emailController;
  late TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
    _emailController = TextEditingController();
    _notesController = TextEditingController();
    _updateControllers();
  }

  @override
  void didUpdateWidget(_SupplierForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.supplier?.id != widget.supplier?.id) {
      _updateControllers();
    }
  }

  void _updateControllers() {
    _nameController.text = widget.supplier?.name ?? '';
    _phoneController.text = widget.supplier?.phone ?? '';
    _addressController.text = widget.supplier?.address ?? '';
    _emailController.text = widget.supplier?.email ?? '';
    _notesController.text = widget.supplier?.notes ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _emailController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.supplier == null ? 'New Supplier' : 'Edit Supplier',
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
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Phone',
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(
                labelText: 'Address',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Notes',
              ),
              maxLines: 3,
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
                        final supplier = Supplier(
                          id: widget.supplier?.id ?? const Uuid().v4(),
                          name: _nameController.text,
                          phone: _phoneController.text.isEmpty
                              ? null
                              : _phoneController.text,
                          address: _addressController.text.isEmpty
                              ? null
                              : _addressController.text,
                          email: _emailController.text.isEmpty
                              ? null
                              : _emailController.text,
                          notes: _notesController.text.isEmpty
                              ? null
                              : _notesController.text,
                          createdAt: widget.supplier?.createdAt ?? now,
                          updatedAt: now,
                          synced: widget.supplier?.synced ?? false,
                        );
                        widget.onSave(supplier);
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
