import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/invoice.dart';
import '../models/customer.dart';
import '../services/database_service.dart';
import '../services/invoice_service.dart';
import '../services/receipt_service.dart';
import '../models/payment_row.dart';
import '../providers/data_refresh_provider.dart';
import '../services/sync_helper.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_title.dart';
import '../widgets/primary_button.dart';

class InstallmentSettlementsScreen extends ConsumerStatefulWidget {
  const InstallmentSettlementsScreen({super.key});

  @override
  ConsumerState<InstallmentSettlementsScreen> createState() =>
      _InstallmentSettlementsScreenState();
}

class _InstallmentSettlementsScreenState
    extends ConsumerState<InstallmentSettlementsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _barcodeController = TextEditingController();
  Invoice? _selectedInvoice;
  final List<PaymentRow> _paymentRows = [];
  final Map<int, TextEditingController> _amountControllers = {};
  final Map<int, TextEditingController> _cardReceiptControllers = {};
  final Map<int, TextEditingController> _chequeNoControllers = {};
  DateTime? _nextDueDate;
  DateTime? _startDate;
  DateTime? _endDate;
  String? _selectedCustomerId;

  @override
  void initState() {
    super.initState();
    _addPaymentRow();
    _barcodeController.addListener(_onBarcodeChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _barcodeController.dispose();
    for (final controller in _amountControllers.values) {
      controller.dispose();
    }
    for (final controller in _cardReceiptControllers.values) {
      controller.dispose();
    }
    for (final controller in _chequeNoControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onBarcodeChanged() {
    final code = _barcodeController.text.trim();
    if (code.length >= 8) {
      final invoice = DatabaseService.invoices.values.firstWhere(
        (inv) => inv.barcode == code && inv.remainingBalance > 0,
        orElse: () => DatabaseService.invoices.values.first,
      );

      if (invoice.barcode == code) {
        setState(() {
          _selectedInvoice = invoice;
          _nextDueDate = invoice.nextDueDate;
        });
        _barcodeController.clear();
      }
    }
  }

  void _addPaymentRow() {
    setState(() {
      final index = _paymentRows.length;
      final row = PaymentRow();
      row.method = 'cash';
      _paymentRows.add(row);
      _amountControllers[index] = TextEditingController();
      _cardReceiptControllers[index] = TextEditingController();
      _chequeNoControllers[index] = TextEditingController();
    });
  }

  @override
  Widget build(BuildContext context) {
    final searchTerm = _searchController.text.toLowerCase();
    var outstandingInvoices = DatabaseService.invoices.values
        .where((inv) => inv.remainingBalance > 0)
        .toList();

    if (_startDate != null) {
      outstandingInvoices = outstandingInvoices
          .where((inv) =>
              inv.date.isAfter(_startDate!.subtract(const Duration(days: 1))))
          .toList();
    }
    if (_endDate != null) {
      outstandingInvoices = outstandingInvoices
          .where((inv) =>
              inv.date.isBefore(_endDate!.add(const Duration(days: 1))))
          .toList();
    }

    if (_selectedCustomerId != null) {
      outstandingInvoices = outstandingInvoices
          .where((inv) => inv.customerId == _selectedCustomerId)
          .toList();
    }

    if (searchTerm.isNotEmpty) {
      outstandingInvoices = outstandingInvoices.where((inv) {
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

    final canPop = Navigator.canPop(context);

    final customers = DatabaseService.customers.values.toList();

    Widget content = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left Panel - Invoice List
                Expanded(
                  flex: 1,
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AppSectionTitle(title: 'Outstanding Invoices'),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _barcodeController,
                          decoration: const InputDecoration(
                            labelText: 'Scan Invoice Barcode',
                            hintText: 'Scan barcode',
                            prefixIcon: Icon(Icons.qr_code_scanner),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _searchController,
                          decoration: const InputDecoration(
                            labelText: 'Search',
                            hintText: 'Search by invoice number or customer',
                            prefixIcon: Icon(Icons.search),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Start Date'),
                                subtitle: Text(
                                  _startDate != null
                                      ? DateFormat('yyyy-MM-dd')
                                          .format(_startDate!)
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
                                      final Customer customer =
                                          options.elementAt(index);
                                      return ListTile(
                                        title: Text(customer.companyName),
                                        subtitle:
                                            Text(customer.salesPersonName),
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
                        Expanded(
                          child: outstandingInvoices.isEmpty
                              ? Center(
                                  child: Text(
                                    'No outstanding invoices',
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                                        ),
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: outstandingInvoices.length,
                                  itemBuilder: (context, index) {
                                    final invoice = outstandingInvoices[index];
                                    final customer = invoice.customerId != null
                                        ? DatabaseService.customers.get(invoice.customerId!)
                                        : null;
                                    final isSelected = _selectedInvoice?.id == invoice.id;
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      decoration: BoxDecoration(
                                        border: isSelected
                                            ? Border.all(
                                                color: Theme.of(context).colorScheme.primary,
                                                width: 2,
                                              )
                                            : Border.all(
                                                color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
                                                width: 1,
                                              ),
                                        borderRadius: BorderRadius.circular(8),
                                        color: isSelected
                                            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.05)
                                            : null,
                                      ),
                                      child: ListTile(
                                        title: Text(
                                          invoice.invoiceNumber,
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                              ),
                                        ),
                                        subtitle: Text(
                                          customer != null
                                              ? '${customer.companyName} - ${customer.salesPersonName}'
                                              : 'Walk-in Customer',
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                        trailing: Text(
                                          NumberFormat.currency(symbol: 'Rs. ')
                                              .format(invoice.remainingBalance),
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                color: Colors.red,
                                              ),
                                        ),
                                        onTap: () {
                                          setState(() {
                                            _selectedInvoice = invoice;
                                            _nextDueDate = invoice.nextDueDate;
                                            _paymentRows.clear();
                                            _addPaymentRow();
                                          });
                                        },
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
                // Right Panel - Payment View
                Expanded(
                  flex: 2,
                  child: _selectedInvoice == null
                      ? AppCard(
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 64,
                                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Select an invoice to view details',
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                                      ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _buildPaymentView(),
                ),
              ],
            ),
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
            'Outstanding Invoices',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        body: content,
      );
    }
    
    return content;
  }

  Widget _buildPaymentView() {
    final invoice = _selectedInvoice!;
    final customer = invoice.customerId != null
        ? DatabaseService.customers.get(invoice.customerId!)
        : null;
    final payments = DatabaseService.payments.values
        .where((p) => p.invoiceId == invoice.id)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final totalPayment = _paymentRows.fold<double>(
      0,
      (sum, row) => sum + (row.amount ?? 0),
    );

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
                if (customer != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Customer: ${customer.companyName}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    'Sales Person: ${customer.salesPersonName}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoCard(
                        'Grand Total',
                        NumberFormat.currency(symbol: 'Rs. ').format(invoice.grandTotal),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildInfoCard(
                        'Paid',
                        NumberFormat.currency(symbol: 'Rs. ').format(invoice.paidAmount),
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildInfoCard(
                        'Remaining',
                        NumberFormat.currency(symbol: 'Rs. ').format(invoice.remainingBalance),
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Payment History
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSectionTitle(title: 'Payment History'),
                const SizedBox(height: 16),
                if (payments.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Center(
                      child: Text(
                        'No payments yet',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                            ),
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: payments.length,
                      itemBuilder: (context, index) {
                        final payment = payments[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          title: Text(
                            payment.method.toUpperCase(),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          subtitle: Text(
                            DateFormat('yyyy-MM-dd HH:mm').format(payment.date),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          trailing: Text(
                            NumberFormat.currency(symbol: 'Rs. ').format(payment.amount),
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // New Payment
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSectionTitle(title: 'New Payment'),
                const SizedBox(height: 16),
                ..._paymentRows.asMap().entries.map((entry) {
                  final index = entry.key;
                  final row = entry.value;
                  return _buildPaymentRow(index, row);
                }),
                const SizedBox(height: 12),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: _addPaymentRow,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Payment'),
                    ),
                    if (_paymentRows.length > 1)
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            final index = _paymentRows.length - 1;
                            _amountControllers[index]?.dispose();
                            _cardReceiptControllers[index]?.dispose();
                            _chequeNoControllers[index]?.dispose();
                            _amountControllers.remove(index);
                            _cardReceiptControllers.remove(index);
                            _chequeNoControllers.remove(index);
                            _paymentRows.removeAt(index);
                          });
                        },
                        icon: const Icon(Icons.remove, size: 18),
                        label: const Text('Remove'),
                      ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Next Due Date'),
                  subtitle: Text(
                    _nextDueDate != null
                        ? DateFormat('yyyy-MM-dd').format(_nextDueDate!)
                        : 'Not set',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.calendar_today, size: 20),
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _nextDueDate ?? DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (date != null) {
                        setState(() {
                          _nextDueDate = date;
                        });
                      }
                    },
                  ),
                ),
                const Divider(),
                const SizedBox(height: 8),
                _buildTotalRow('Remaining Balance', invoice.remainingBalance),
                _buildTotalRow('New Payment', totalPayment),
                _buildTotalRow(
                  'New Remaining',
                  invoice.remainingBalance - totalPayment,
                  isBold: true,
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Save Payment & Print Receipt',
                  icon: Icons.save,
                  onPressed: _savePayment,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String label, String value, {Color? color}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).colorScheme.surface.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: color != null ? null : Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color != null ? Colors.white : null,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color != null ? Colors.white : null,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentRow(int index, PaymentRow row) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          DropdownButtonFormField<String>(
            value: row.method,
            decoration: const InputDecoration(
              labelText: 'Payment Method',
              isDense: true,
            ),
            items: const [
              DropdownMenuItem(value: 'cash', child: Text('Cash')),
              DropdownMenuItem(value: 'card', child: Text('Card')),
              DropdownMenuItem(value: 'cheque', child: Text('Cheque')),
              DropdownMenuItem(value: 'credit', child: Text('Credit')),
            ],
            onChanged: (value) {
              setState(() {
                row.method = value;
              });
            },
          ),
          const SizedBox(height: 12),
          TextField(
            key: ValueKey('amount_$index'),
            decoration: const InputDecoration(
              labelText: 'Amount',
              isDense: true,
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            controller: _amountControllers[index]!,
            onChanged: (value) {
              setState(() {
                row.amount = double.tryParse(value);
              });
            },
          ),
          if (row.method == 'card') ...[
            const SizedBox(height: 12),
            TextField(
              key: ValueKey('card_$index'),
              decoration: const InputDecoration(
                labelText: 'Card Receipt No',
                isDense: true,
              ),
              controller: _cardReceiptControllers[index]!,
              onChanged: (value) {
                row.cardReceiptNo = value;
              },
            ),
          ],
          if (row.method == 'cheque') ...[
            const SizedBox(height: 12),
            TextField(
              key: ValueKey('cheque_$index'),
              decoration: const InputDecoration(
                labelText: 'Cheque No',
                isDense: true,
              ),
              controller: _chequeNoControllers[index]!,
              onChanged: (value) {
                row.chequeNo = value;
              },
            ),
          ],
        ],
      ),
    );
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

  Future<void> _savePayment() async {
    if (_selectedInvoice == null) return;

    final paymentInputs = _paymentRows
        .where((row) =>
            row.method != null && row.amount != null && row.amount! > 0)
        .map((row) => PaymentInput(
              method: row.method!,
              amount: row.amount!,
              cardReceiptNo: row.cardReceiptNo,
              chequeNo: row.chequeNo,
              remarks: row.remarks,
              creditNoteId: row.creditNoteId,
            ))
        .toList();

    if (paymentInputs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one payment'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      await InvoiceService.addPayment(
        invoiceId: _selectedInvoice!.id,
        payments: paymentInputs,
        nextDueDate: _nextDueDate,
      );

      final customer = _selectedInvoice!.customerId != null
          ? DatabaseService.customers.get(_selectedInvoice!.customerId!)
          : null;
      await _showPrintOptionsDialog(_selectedInvoice!, customer);

      setState(() {
        _selectedInvoice = null;
        _paymentRows.clear();
        _addPaymentRow();
        _nextDueDate = null;
      });

      refreshData(ref);
      SyncHelper.triggerSync();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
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

  Future<void> _showPrintOptionsDialog(Invoice invoice, Customer? customer) async {
    final receiptText = ReceiptService.buildInvoiceReceiptText(invoice, customer);
    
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
                    'Receipt Preview',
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
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () async {
                      Navigator.pop(context);
                      final copiesController = TextEditingController(text: '1');
                      if (!mounted) return;
                      final dialogContext = context;
                      final messenger = ScaffoldMessenger.of(context);
                      final result = await showDialog<int>(
                        context: dialogContext,
                        builder: (context) => AlertDialog(
                          title: const Text('Print Receipt'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('How many copies?'),
                              const SizedBox(height: 16),
                              TextField(
                                controller: copiesController,
                                decoration: const InputDecoration(
                                  labelText: 'Number of Copies',
                                ),
                                keyboardType: TextInputType.number,
                                autofocus: true,
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, 0),
                              child: const Text('Cancel'),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                final copies = int.tryParse(copiesController.text) ?? 1;
                                Navigator.pop(context, copies);
                              },
                              child: const Text('Print'),
                            ),
                          ],
                        ),
                      );
                      
                      if (result != null && result > 0) {
                        for (int i = 0; i < result; i++) {
                          await ReceiptService.printSalesReceipt(invoice, customer);
                        }
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Printed $result copy/copies'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.print),
                    label: const Text('Print'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
