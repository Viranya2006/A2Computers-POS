import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/customer.dart';
import '../services/database_service.dart';
import '../services/sync_helper.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_title.dart';
import '../widgets/app_data_table.dart';
import '../widgets/primary_button.dart';

class CustomerManagementScreen extends StatefulWidget {
  final bool isSelectionMode;

  const CustomerManagementScreen({
    super.key,
    this.isSelectionMode = false,
  });

  @override
  State<CustomerManagementScreen> createState() =>
      _CustomerManagementScreenState();
}

class _CustomerManagementScreenState extends State<CustomerManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  Customer? _editingCustomer;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchTerm = _searchController.text.toLowerCase();
    final customers = DatabaseService.customers.values.where((c) {
      return searchTerm.isEmpty ||
          c.companyName.toLowerCase().contains(searchTerm) ||
          c.salesPersonName.toLowerCase().contains(searchTerm);
    }).toList();

    // If in selection mode (dialog), we might not have a Navigator that can pop in the same way
    // or we might want a different layout.
    // But for now, let's assume it's pushed or shown in a way that fits.
    // If it's a Dialog, we probably don't want the Scaffold/AppBar if it's embedded,
    // but if it's a full screen dialog, Scaffold is fine.
    // Let's stick to the existing layout but adjust the "Actions" column if selecting.

    Widget content = Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Panel - Customer List
          Expanded(
            flex: 2,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppSectionTitle(
                        title: widget.isSelectionMode
                            ? 'Select Customer'
                            : 'Customers',
                      ),
                      PrimaryButton(
                        label: 'Add Customer',
                        icon: Icons.add,
                        width: 160,
                        onPressed: () {
                          setState(() {
                            _editingCustomer = null;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      labelText: 'Search Customers',
                      hintText: 'Search by company or sales person name',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: customers.isEmpty
                        ? Center(
                            child: Text(
                              'No customers found',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.5),
                                  ),
                            ),
                          )
                        : AppDataTable(
                            columns: [
                              const DataColumn(label: Text('Company')),
                              const DataColumn(label: Text('Sales Person')),
                              const DataColumn(label: Text('Phone')),
                              const DataColumn(label: Text('Address')),
                              DataColumn(
                                label: SizedBox(
                                  width: widget.isSelectionMode ? 120 : 100,
                                  child: const Text('Actions'),
                                ),
                              ),
                            ],
                            rows: customers.map((customer) {
                              return DataRow(
                                cells: [
                                  DataCell(
                                    Text(
                                      customer.companyName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      customer.salesPersonName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      customer.phone ?? '-',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                  DataCell(
                                    SizedBox(
                                      width: 150,
                                      child: Text(
                                        customer.address ?? '-',
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (widget.isSelectionMode)
                                            Padding(
                                              padding: const EdgeInsets.only(right: 8.0),
                                              child: ElevatedButton(
                                                onPressed: () {
                                                  Navigator.pop(context, customer);
                                                },
                                                style: ElevatedButton.styleFrom(
                                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                                  minimumSize: Size.zero,
                                                ),
                                                child: const Text('Select'),
                                              ),
                                            ),
                                          IconButton(
                                            icon: const Icon(Icons.edit, size: 20),
                                            onPressed: () {
                                              setState(() {
                                                _editingCustomer = customer;
                                              });
                                            },
                                            tooltip: 'Edit',
                                          ),
                                          if (!widget.isSelectionMode)
                                            IconButton(
                                              icon: const Icon(Icons.delete,
                                                  size: 20),
                                              color: Colors.red,
                                              onPressed: () =>
                                                  _deleteCustomer(customer),
                                              tooltip: 'Delete',
                                            ),
                                        ],
                                      ),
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
              child: _CustomerForm(
                customer: _editingCustomer,
                onSave: (customer) {
                  _saveCustomer(customer);
                  setState(() {
                    _editingCustomer = null;
                  });
                },
                onCancel: () {
                  setState(() {
                    _editingCustomer = null;
                  });
                },
              ),
            ),
          ),
        ],
      ),
    );

    // If it's selection mode, we might be in a Dialog, so we don't need Scaffold/AppBar
    // But if we want to keep consistency, we can check if we are in a route that implies a full screen.
    // For simplicity, if isSelectionMode is true, we return content directly (assuming it's wrapped in Dialog or similar)
    // OR we can return a Scaffold if we want it to look like a full screen dialog.
    // The user asked for a "modal dialog".
    if (widget.isSelectionMode) {
      return SizedBox(
        width: 1000, // Fixed width for dialog
        height: 700, // Fixed height for dialog
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: content,
        ),
      );
    }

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
          'Customers',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      body: content,
    );
  }

  void _saveCustomer(Customer customer) {
    DatabaseService.customers.put(customer.id, customer);
    SyncHelper.triggerSync();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Customer saved'),
        backgroundColor: Colors.green,
      ),
    );
    
    if (widget.isSelectionMode) {
      Navigator.pop(context, customer);
    }
  }

  void _deleteCustomer(Customer customer) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Customer'),
        content: Text('Delete ${customer.companyName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              DatabaseService.customers.delete(customer.id);
              Navigator.pop(context);
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Customer deleted'),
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

class _CustomerForm extends StatefulWidget {
  final Customer? customer;
  final Function(Customer) onSave;
  final VoidCallback onCancel;

  const _CustomerForm({
    required this.customer,
    required this.onSave,
    required this.onCancel,
  });

  @override
  State<_CustomerForm> createState() => _CustomerFormState();
}

class _CustomerFormState extends State<_CustomerForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _companyNameController;
  late TextEditingController _salesPersonNameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _emailController;
  late TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _companyNameController = TextEditingController();
    _salesPersonNameController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
    _emailController = TextEditingController();
    _notesController = TextEditingController();
    _updateControllers();
  }

  @override
  void didUpdateWidget(_CustomerForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.customer?.id != widget.customer?.id) {
      _updateControllers();
    }
  }

  void _updateControllers() {
    _companyNameController.text = widget.customer?.companyName ?? '';
    _salesPersonNameController.text = widget.customer?.salesPersonName ?? '';
    _phoneController.text = widget.customer?.phone ?? '';
    _addressController.text = widget.customer?.address ?? '';
    _emailController.text = widget.customer?.email ?? '';
    _notesController.text = widget.customer?.notes ?? '';
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _salesPersonNameController.dispose();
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
              widget.customer == null ? 'New Customer' : 'Edit Customer',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _companyNameController,
              decoration: const InputDecoration(
                labelText: 'Company Name *',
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
              controller: _salesPersonNameController,
              decoration: const InputDecoration(
                labelText: 'Sales Person Name *',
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
                        final customer = Customer(
                          id: widget.customer?.id ?? const Uuid().v4(),
                          companyName: _companyNameController.text,
                          salesPersonName: _salesPersonNameController.text,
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
                          createdAt: widget.customer?.createdAt ?? now,
                          updatedAt: now,
                          synced: widget.customer?.synced ?? false,
                        );
                        widget.onSave(customer);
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
