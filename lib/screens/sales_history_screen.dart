import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/invoice.dart';
import '../models/customer.dart';
import '../services/database_service.dart';
import '../services/receipt_service.dart';
import '../providers/data_refresh_provider.dart';

class SalesHistoryScreen extends ConsumerStatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  ConsumerState<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends ConsumerState<SalesHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Watch refresh provider to rebuild when data changes
    ref.watch(dataRefreshProvider);
    
    final searchTerm = _searchController.text.toLowerCase();
    var invoices = DatabaseService.invoices.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    // Filter by date range
    if (_startDate != null) {
      invoices = invoices
          .where((inv) =>
              inv.date.isAfter(_startDate!.subtract(const Duration(days: 1))))
          .toList();
    }
    if (_endDate != null) {
      invoices = invoices
          .where((inv) =>
              inv.date.isBefore(_endDate!.add(const Duration(days: 1))))
          .toList();
    }

    // Filter by search term
    if (searchTerm.isNotEmpty) {
      invoices = invoices.where((inv) {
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales History'),
      ),
      body: Column(
        children: [
          // Filters
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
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
                          title: const Text('Start Date'),
                          subtitle: Text(
                            _startDate != null
                                ? DateFormat('yyyy-MM-dd').format(_startDate!)
                                : 'All',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.calendar_today),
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
                          title: const Text('End Date'),
                          subtitle: Text(
                            _endDate != null
                                ? DateFormat('yyyy-MM-dd').format(_endDate!)
                                : 'All',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.calendar_today),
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
                          });
                        },
                        child: const Text('Clear Filters'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Invoice List
          Expanded(
            child: invoices.isEmpty
                ? const Center(child: Text('No invoices found'))
                : ListView.builder(
                    itemCount: invoices.length,
                    itemBuilder: (context, index) {
                      final invoice = invoices[index];
                      final customer = invoice.customerId != null
                          ? DatabaseService.customers.get(invoice.customerId!)
                          : null;
                      final payments = DatabaseService.payments.values
                          .where((p) => p.invoiceId == invoice.id)
                          .toList();
                      final paymentMethods = payments
                          .map((p) =>
                              '${p.method.toUpperCase()}: ${NumberFormat.currency(symbol: 'Rs. ').format(p.amount)}')
                          .join(' | ');

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: ListTile(
                          title: Text('Invoice: ${invoice.invoiceNumber}'),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat('yyyy-MM-dd HH:mm')
                                    .format(invoice.date),
                              ),
                              if (customer != null)
                                Text(
                                  '${customer.companyName} - ${customer.salesPersonName}',
                                ),
                              Text(
                                'Total: ${NumberFormat.currency(symbol: 'Rs. ').format(invoice.grandTotal)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              if (paymentMethods.isNotEmpty)
                                Text('Payments: $paymentMethods'),
                              Text('Status: ${invoice.status}'),
                            ],
                          ),
                          trailing: PopupMenuButton(
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'preview',
                                child: Row(
                                  children: [
                                    Icon(Icons.preview),
                                    SizedBox(width: 8),
                                    Text('Preview Receipt'),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'print',
                                child: Row(
                                  children: [
                                    Icon(Icons.print),
                                    SizedBox(width: 8),
                                    Text('Print Receipt'),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'print_multiple',
                                child: Row(
                                  children: [
                                    Icon(Icons.print),
                                    SizedBox(width: 8),
                                    Text('Print Multiple Copies'),
                                  ],
                                ),
                              ),
                            ],
                            onSelected: (value) async {
                              if (value == 'preview') {
                                await _showReceiptPreviewDialog(
                                  invoice,
                                  customer,
                                );
                              } else if (value == 'print') {
                                await ReceiptService.printSalesReceipt(
                                  invoice,
                                  customer,
                                );
                              } else if (value == 'print_multiple') {
                                await _showPrintMultipleDialog(
                                    invoice, customer);
                              }
                            },
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showReceiptPreviewDialog(
    Invoice invoice,
    Customer? customer,
  ) async {
    // Generate plain text receipt for dot matrix preview
    final receiptText = ReceiptService.buildInvoiceReceiptText(invoice, customer);
    
    if (!mounted) return;
    
    // Show preview dialog
    await showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          width: MediaQuery.of(context).size.width * 0.9,
          height: MediaQuery.of(context).size.height * 0.9,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Receipt Preview (Dot Matrix Format)',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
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
                    border: Border.all(color: Colors.grey.shade300),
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
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () async {
                      Navigator.pop(context);
                      // Show print options dialog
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
                              const Text('How many copies would you like to print?'),
                              const SizedBox(height: 16),
                              TextField(
                                controller: copiesController,
                                decoration: const InputDecoration(
                                  labelText: 'Number of Copies',
                                  border: OutlineInputBorder(),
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
                        if (!mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text('Printed $result copy/copies'),
                          ),
                        );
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

  Future<void> _showPrintMultipleDialog(
    Invoice invoice,
    Customer? customer,
  ) async {
    final copiesController = TextEditingController(text: '1');
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Print Multiple Copies'),
        content: TextField(
          controller: copiesController,
          decoration: const InputDecoration(
            labelText: 'Number of Copies',
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final copies = int.tryParse(copiesController.text) ?? 1;
              if (copies > 0) {
                if (!mounted) return;
                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);
                navigator.pop();
                for (int i = 0; i < copies; i++) {
                  await ReceiptService.printSalesReceipt(invoice, customer);
                }
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Printed $copies copy/copies'),
                    ),
                  );
                }
              }
            },
            child: const Text('Print'),
          ),
        ],
      ),
    );
  }
}
