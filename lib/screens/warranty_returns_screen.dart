import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/invoice.dart';
import '../models/return_item.dart';
import '../models/return_record.dart';
import '../models/customer.dart';
import '../services/database_service.dart';
import '../services/warranty_returns_service.dart';
import '../services/return_service.dart';
import '../services/receipt_service.dart';
import '../providers/data_refresh_provider.dart';
import '../services/sync_helper.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_title.dart';
import '../widgets/primary_button.dart';

class WarrantyReturnsScreen extends ConsumerStatefulWidget {
  const WarrantyReturnsScreen({super.key});

  @override
  ConsumerState<WarrantyReturnsScreen> createState() => _WarrantyReturnsScreenState();
}

class _WarrantyReturnsScreenState extends ConsumerState<WarrantyReturnsScreen> {
  final TextEditingController _searchController = TextEditingController();
  Invoice? _selectedInvoice;
  final Map<String, double> _returnQuantities = {};
  String _refundType = 'cash';
  double _cashRefundAmount = 0;
  double _creditRefundAmount = 0;
  String? _errorMessage;
  List<Invoice> _invoicesWithWarranty = [];
  final TextEditingController _cashAmountController = TextEditingController();
  final TextEditingController _creditAmountController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  String? _selectedCustomerId;

  @override
  void initState() {
    super.initState();
    _loadInvoicesWithWarranty();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _cashAmountController.dispose();
    _creditAmountController.dispose();
    super.dispose();
  }

  void _loadInvoicesWithWarranty() {
    setState(() {
      _invoicesWithWarranty = WarrantyReturnsService.getInvoicesWithWarrantyItems();
    });
  }

  void _onSearchSubmitted(String value) {
    _searchInvoice(value);
  }

  void _searchInvoice(String input) {
    setState(() {
      _errorMessage = null;
      _selectedInvoice = null;
      _returnQuantities.clear();
      _cashRefundAmount = 0;
      _creditRefundAmount = 0;
    });

    final invoice = WarrantyReturnsService.findInvoiceByNumberOrBarcode(input);

    if (invoice == null) {
      setState(() {
        _errorMessage = 'Invoice not found. Please check the invoice number.';
      });
      return;
    }

    final warrantyItems = WarrantyReturnsService.getWarrantyItems(invoice);
    if (warrantyItems.isEmpty) {
      setState(() {
        _errorMessage = 'No items with warranty found in this invoice.';
        _selectedInvoice = invoice;
      });
      return;
    }

    setState(() {
      _selectedInvoice = invoice;
      _errorMessage = null;
    });
  }

  void _selectInvoiceFromList(Invoice invoice) {
    setState(() {
      _selectedInvoice = invoice;
      _returnQuantities.clear();
      _cashRefundAmount = 0;
      _creditRefundAmount = 0;
      _errorMessage = null;
      _searchController.text = invoice.invoiceNumber;
    });
  }

  void _updateRefundAmounts() {
    if (_selectedInvoice == null) return;

    double totalRefund = 0;
    for (final entry in _returnQuantities.entries) {
      if (entry.value > 0) {
        final item = _selectedInvoice!.items.firstWhere(
          (i) => i.productId == entry.key,
        );
        final refundPerItem = item.totalAfterDiscount / item.qty;
        totalRefund += refundPerItem * entry.value;
      }
    }

    if (_refundType == 'cash') {
      _cashRefundAmount = totalRefund;
      _creditRefundAmount = 0;
    } else if (_refundType == 'credit') {
      _creditRefundAmount = totalRefund;
      _cashRefundAmount = 0;
    } else {
      _cashRefundAmount = totalRefund / 2;
      _creditRefundAmount = totalRefund / 2;
    }
    
    _cashAmountController.text = _cashRefundAmount.toStringAsFixed(2);
    _creditAmountController.text = _creditRefundAmount.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final customers = DatabaseService.customers.values.toList();
    final searchTerm = _searchController.text.toLowerCase();
    var filteredInvoices = _invoicesWithWarranty;

    if (_startDate != null) {
      filteredInvoices = filteredInvoices
          .where((inv) =>
              inv.date.isAfter(_startDate!.subtract(const Duration(days: 1))))
          .toList();
    }
    if (_endDate != null) {
      filteredInvoices = filteredInvoices
          .where((inv) =>
              inv.date.isBefore(_endDate!.add(const Duration(days: 1))))
          .toList();
    }

    if (_selectedCustomerId != null) {
      filteredInvoices = filteredInvoices
          .where((inv) => inv.customerId == _selectedCustomerId)
          .toList();
    }

    if (searchTerm.isNotEmpty) {
      filteredInvoices = filteredInvoices.where((inv) {
        final customer = inv.customerId != null
            ? DatabaseService.customers.get(inv.customerId!)
            : null;
        return inv.invoiceNumber.toLowerCase().contains(searchTerm) ||
            (customer?.companyName.toLowerCase().contains(searchTerm) ??
                false) ||
            (customer?.salesPersonName.toLowerCase().contains(searchTerm) ??
                false);
      }).toList();
    }
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Panel - Invoice Search & List
          Expanded(
            flex: 1,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionTitle(title: 'Search Invoice'),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      labelText: 'Invoice Number or Barcode',
                      hintText: 'Enter invoice number or scan',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onSubmitted: _onSearchSubmitted,
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: 'Search',
                    icon: Icons.search,
                    onPressed: () => _searchInvoice(_searchController.text),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error, color: Colors.red.shade700, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(color: Colors.red.shade700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Start Date'),
                          subtitle: Text(
                            _startDate != null
                                ? DateFormat('yyyy-MM-dd').format(_startDate!)
                                : 'All',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.calendar_today, size: 20),
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: _startDate ?? DateTime.now(),
                                firstDate: DateTime(2020),
                                lastDate: DateTime.now(),
                              );
                              if (date != null) {
                                setState(() {
                                  _startDate = date;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('End Date'),
                          subtitle: Text(
                            _endDate != null
                                ? DateFormat('yyyy-MM-dd').format(_endDate!)
                                : 'All',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.calendar_today, size: 20),
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: _endDate ?? DateTime.now(),
                                firstDate: _startDate ?? DateTime(2020),
                                lastDate: DateTime.now(),
                              );
                              if (date != null) {
                                setState(() {
                                  _endDate = date;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _startDate = null;
                            _endDate = null;
                            _selectedCustomerId = null;
                          });
                        },
                        child: const Text('Clear Filters'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Autocomplete<Customer>(
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      final query = textEditingValue.text.toLowerCase();
                      if (query.isEmpty) {
                        return customers;
                      }
                      return customers.where((Customer customer) =>
                          customer.companyName
                              .toLowerCase()
                              .contains(query) ||
                          customer.salesPersonName
                              .toLowerCase()
                              .contains(query));
                    },
                    displayStringForOption: (Customer customer) =>
                        '${customer.companyName} - ${customer.salesPersonName}',
                    onSelected: (Customer customer) {
                      setState(() {
                        _selectedCustomerId = customer.id;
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
                          labelText: 'Filter by Customer',
                          isDense: true,
                        ),
                        onSubmitted: (_) => onFieldSubmitted(),
                        onChanged: (_) {
                          if (controller.text.isEmpty) {
                            setState(() {
                              _selectedCustomerId = null;
                            });
                          }
                        },
                      );
                    },
                    optionsViewBuilder: (
                      BuildContext context,
                      AutocompleteOnSelected<Customer> onSelected,
                      Iterable<Customer> options,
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
                                final Customer customer = options.elementAt(index);
                                return ListTile(
                                  title: Text(customer.companyName),
                                  subtitle: Text(customer.salesPersonName),
                                  onTap: () => onSelected(customer),
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  const AppSectionTitle(title: 'Invoices with Warranty'),
                  const SizedBox(height: 16),
                  Expanded(
                    child: filteredInvoices.isEmpty
                        ? Center(
                            child: Text(
                              'No invoices with warranty items found',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                                  ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: filteredInvoices.length,
                            itemBuilder: (context, index) {
                              final invoice = filteredInvoices[index];
                              final customer = invoice.customerId != null
                                  ? DatabaseService.customers.get(invoice.customerId!)
                                  : null;
                              final warrantyCount =
                                  WarrantyReturnsService.countWarrantyItems(invoice);
                              final validWarrantyCount =
                                  WarrantyReturnsService.countValidWarrantyItems(invoice);
                              final isSelected = _selectedInvoice?.id == invoice.id;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: isSelected
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context).dividerColor,
                                    width: isSelected ? 2 : 1,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                  color: isSelected
                                      ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.05)
                                      : null,
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(12),
                                  title: Text(
                                    invoice.invoiceNumber,
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 4),
                                      Text(
                                        DateFormat('yyyy-MM-dd').format(invoice.date),
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                      if (customer != null)
                                        Text(
                                          '${customer.companyName}${customer.salesPersonName.isNotEmpty ? ' - ${customer.salesPersonName}' : ''}',
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Warranty Items: $warrantyCount (Valid: $validWarrantyCount)',
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: validWarrantyCount > 0
                                                  ? Colors.green
                                                  : Colors.orange,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ],
                                  ),
                                  onTap: () => _selectInvoiceFromList(invoice),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Right Panel - Return Processing
          Expanded(
            flex: 2,
            child: _selectedInvoice == null
                ? AppCard(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.assignment_return_outlined,
                            size: 64,
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Search for an invoice or select from the list',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                                ),
                          ),
                        ],
                      ),
                    ),
                  )
                : _buildReturnView(),
          ),
        ],
      ),
    );
  }

  Widget _buildReturnView() {
    final invoice = _selectedInvoice!;
    final customer = invoice.customerId != null
        ? DatabaseService.customers.get(invoice.customerId!)
        : null;
    final warrantyItems = WarrantyReturnsService.getWarrantyItems(invoice);
    final now = DateTime.now();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Invoice Summary
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSectionTitle(title: 'Invoice: ${invoice.invoiceNumber}'),
                const SizedBox(height: 8),
                Text(
                  'Purchase Date: ${DateFormat('yyyy-MM-dd').format(invoice.date)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (customer != null) ...[
                  const SizedBox(height: 4),
                  Text('Customer: ${customer.companyName}'),
                  if (customer.salesPersonName.isNotEmpty)
                    Text('Sales Person: ${customer.salesPersonName}'),
                  if (customer.phone != null) Text('Phone: ${customer.phone}'),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Warranty Items
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSectionTitle(title: 'Warranty Items'),
                const SizedBox(height: 16),
                if (warrantyItems.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.warning, color: Colors.orange, size: 20),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'No items with warranty found in this invoice.',
                            style: TextStyle(color: Colors.orange),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...warrantyItems.map((item) {
                    final isInWarranty = WarrantyReturnsService.isItemInWarranty(
                        invoice, item, now);
                    final warrantyEndDate =
                        WarrantyReturnsService.getWarrantyEndDate(invoice, item);
                    final returnQty = _returnQuantities[item.productId] ?? 0;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: isInWarranty
                              ? Theme.of(context).dividerColor
                              : Colors.grey.withValues(alpha: 0.3),
                        ),
                        borderRadius: BorderRadius.circular(8),
                        color: isInWarranty
                            ? null
                            : Colors.grey.withValues(alpha: 0.1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Qty Purchased: ${item.qty.toStringAsFixed(0)}',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                    Text(
                                      'Price: ${NumberFormat.currency(symbol: 'Rs. ').format(item.totalAfterDiscount)}',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Warranty: ${item.warrantyMonths} months',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    if (warrantyEndDate != null)
                                      Text(
                                        'Warranty End: ${DateFormat('yyyy-MM-dd').format(warrantyEndDate)}',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                  ],
                                ),
                              ),
                              if (isInWarranty)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle_outline, size: 20),
                                      onPressed: () {
                                        if (returnQty > 0) {
                                          setState(() {
                                            _returnQuantities[item.productId] =
                                                returnQty - 1;
                                            _updateRefundAmounts();
                                          });
                                        }
                                      },
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                      child: Text(
                                        returnQty.toStringAsFixed(0),
                                        style: Theme.of(context).textTheme.titleMedium,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle_outline, size: 20),
                                      onPressed: () {
                                        if (returnQty < item.qty) {
                                          setState(() {
                                            _returnQuantities[item.productId] =
                                                returnQty + 1;
                                            _updateRefundAmounts();
                                          });
                                        }
                                      },
                                    ),
                                  ],
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'Warranty\nExpired',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isInWarranty
                                  ? Colors.green.withValues(alpha: 0.1)
                                  : Colors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              isInWarranty ? 'IN WARRANTY' : 'EXPIRED',
                              style: TextStyle(
                                color: isInWarranty
                                    ? Colors.green.shade700
                                    : Colors.red.shade700,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
          if (warrantyItems.isNotEmpty) ...[
            const SizedBox(height: 16),
            // Refund Type
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionTitle(title: 'Refund Type'),
                  const SizedBox(height: 16),
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Cash'),
                    value: 'cash',
                    groupValue: _refundType,
                    onChanged: (value) {
                      setState(() {
                        _refundType = value!;
                        _updateRefundAmounts();
                      });
                    },
                  ),
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Store Credit'),
                    value: 'credit',
                    groupValue: _refundType,
                    onChanged: (value) {
                      setState(() {
                        _refundType = value!;
                        _updateRefundAmounts();
                      });
                    },
                  ),
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mixed (Cash + Credit)'),
                    value: 'mixed',
                    groupValue: _refundType,
                    onChanged: (value) {
                      setState(() {
                        _refundType = value!;
                        _updateRefundAmounts();
                      });
                    },
                  ),
                  if (_refundType == 'mixed') ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: _cashAmountController,
                      decoration: const InputDecoration(
                        labelText: 'Cash Amount',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (value) {
                        setState(() {
                          _cashRefundAmount = double.tryParse(value) ?? 0;
                          _creditRefundAmount = _getTotalRefund() - _cashRefundAmount;
                          _creditAmountController.text = _creditRefundAmount.toStringAsFixed(2);
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _creditAmountController,
                      decoration: const InputDecoration(
                        labelText: 'Credit Amount',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (value) {
                        setState(() {
                          _creditRefundAmount = double.tryParse(value) ?? 0;
                        });
                      },
                    ),
                  ],
                  const Divider(),
                  const SizedBox(height: 8),
                  _buildTotalRow(
                    'Total Refund',
                    _getTotalRefund(),
                    isBold: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _showReceiptPreview,
                    icon: const Icon(Icons.preview, size: 18),
                    label: const Text('Preview Receipt'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PrimaryButton(
                    label: 'Process Return & Print',
                    icon: Icons.check_circle,
                    onPressed: () => _showReceiptPreview(showProcessButton: true),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  double _getTotalRefund() {
    if (_selectedInvoice == null) return 0;

    double total = 0;
    for (final entry in _returnQuantities.entries) {
      if (entry.value > 0) {
        final item = _selectedInvoice!.items.firstWhere(
          (i) => i.productId == entry.key,
        );
        final refundPerItem = item.totalAfterDiscount / item.qty;
        total += refundPerItem * entry.value;
      }
    }
    return total;
  }

  Widget _buildTotalRow(String label, double amount, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: isBold
                ? Theme.of(context).textTheme.titleMedium
                : Theme.of(context).textTheme.bodyMedium,
          ),
          Text(
            NumberFormat.currency(symbol: 'Rs. ').format(amount),
            style: (isBold
                    ? Theme.of(context).textTheme.titleMedium
                    : Theme.of(context).textTheme.bodyMedium)
                ?.copyWith(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showReceiptPreview({bool showProcessButton = false}) async {
    if (_selectedInvoice == null) return;

    final itemsToReturn = _returnQuantities.entries
        .where((e) => e.value > 0)
        .map((e) {
          final item = _selectedInvoice!.items.firstWhere(
            (i) => i.productId == e.key,
          );
          final refundPerItem = item.totalAfterDiscount / item.qty;
          return ReturnItem(
            productId: e.key,
            name: item.name,
            qty: e.value,
            refundAmountPerItem: refundPerItem,
          );
        })
        .toList();

    if (itemsToReturn.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select items to return'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final totalRefund = _getTotalRefund();

    final previewReturnRecord = ReturnRecord(
      id: const Uuid().v4(),
      invoiceId: _selectedInvoice!.id,
      customerId: _selectedInvoice!.customerId ?? '',
      date: DateTime.now(),
      itemsReturned: itemsToReturn,
      refundType: _refundType,
      refundAmount: totalRefund,
      creditNoteId: null,
      notes: null,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      synced: false,
    );

    final customer = _selectedInvoice!.customerId != null
        ? DatabaseService.customers.get(_selectedInvoice!.customerId!)
        : null;

    final receiptText = ReceiptService.buildReturnReceiptText(
      previewReturnRecord,
      _selectedInvoice!,
      customer,
      cashAmount: _refundType == 'mixed' || _refundType == 'cash' ? _cashRefundAmount : null,
      creditAmount: _refundType == 'mixed' || _refundType == 'credit' ? _creditRefundAmount : null,
    );

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          width: MediaQuery.of(context).size.width * 0.9,
          height: MediaQuery.of(context).size.height * 0.9,
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Return Receipt Preview (Dot Matrix Format)',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.3)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      receiptText,
                      style: const TextStyle(
                        fontFamily: 'Courier New',
                        fontSize: 12,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                  if (showProcessButton) ...[
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () async {
                        Navigator.pop(context);
                        await _processReturn();
                      },
                      icon: const Icon(Icons.print),
                      label: const Text('Process & Print'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _processReturn() async {
    if (_selectedInvoice == null) return;

    final itemsToReturn = _returnQuantities.entries
        .where((e) => e.value > 0)
        .map((e) {
          final item = _selectedInvoice!.items.firstWhere(
            (i) => i.productId == e.key,
          );
          final refundPerItem = item.totalAfterDiscount / item.qty;
          return ReturnItem(
            productId: e.key,
            name: item.name,
            qty: e.value,
            refundAmountPerItem: refundPerItem,
          );
        })
        .toList();

    if (itemsToReturn.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select items to return'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final now = DateTime.now();
    for (final returnItem in itemsToReturn) {
      final invoiceItem = _selectedInvoice!.items.firstWhere(
        (i) => i.productId == returnItem.productId,
      );
      if (!WarrantyReturnsService.isItemInWarranty(
          _selectedInvoice!, invoiceItem, now)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Warranty expired for ${invoiceItem.name}. Cannot process warranty return.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    try {
      final returnRecord = await ReturnService.processReturn(
        invoiceId: _selectedInvoice!.id,
        customerId: _selectedInvoice!.customerId ?? '',
        itemsReturned: itemsToReturn,
        refundType: _refundType,
        cashRefundAmount: _cashRefundAmount,
        creditRefundAmount: _creditRefundAmount,
      );

      await ReceiptService.printReturnReceipt(returnRecord);

      setState(() {
        _selectedInvoice = null;
        _returnQuantities.clear();
        _cashRefundAmount = 0;
        _creditRefundAmount = 0;
        _searchController.clear();
        _errorMessage = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Return processed successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }

      _loadInvoicesWithWarranty();
      refreshData(ref);
      SyncHelper.triggerSync();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
