import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/product.dart';
import '../models/customer.dart';
import '../models/invoice.dart';
import '../models/invoice_item.dart';
import '../models/payment.dart';
import '../models/cash_flow.dart';
import '../services/database_service.dart';
import '../services/invoice_service.dart';
import '../services/receipt_service.dart';
import '../models/payment_row.dart';
import '../providers/data_refresh_provider.dart';
import '../services/sync_helper.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_title.dart';

import 'customer_management_screen.dart';
import 'sales_history_screen.dart';

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  final TextEditingController _barcodeController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final List<InvoiceItem> _cartItems = [];
  Customer? _selectedCustomer;
  final List<PaymentRow> _paymentRows = [];
  final Map<int, TextEditingController> _amountControllers = {};
  final Map<int, TextEditingController> _cardReceiptControllers = {};
  final Map<int, TextEditingController> _chequeNoControllers = {};
  final Map<int, TextEditingController> _discountControllers = {};
  final Map<int, TextEditingController> _qtyControllers = {};
  final Map<int, bool> _discountIsPercentage = {};
  bool _isInstallment = false;
  DateTime? _nextDueDate;
  
  Invoice? _editingInvoice;

  @override
  void initState() {
    super.initState();
    _addPaymentRow();
    _barcodeController.addListener(_onBarcodeChanged);
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _searchController.dispose();
    for (var controller in _qtyControllers.values) {
      controller.dispose();
    }
    for (var controller in _discountControllers.values) {
      controller.dispose();
    }
    for (var controller in _amountControllers.values) {
      controller.dispose();
    }
    for (var controller in _cardReceiptControllers.values) {
      controller.dispose();
    }
    for (var controller in _chequeNoControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onBarcodeChanged() {
    final barcode = _barcodeController.text.trim();
    if (barcode.isEmpty) return;

    // 1. Check for Invoice (Edit Mode)
    Invoice? foundInvoice;
    try {
      foundInvoice = DatabaseService.invoices.values.firstWhere(
        (inv) => inv.invoiceNumber == barcode || inv.barcode == barcode,
      );
    } catch (e) {
      // Invoice not found, continue to product search
    }

    if (foundInvoice != null && foundInvoice.id.isNotEmpty) {
      // Get the invoice directly from database to ensure we have the latest version
      final invoice = DatabaseService.invoices.get(foundInvoice.id);
      if (invoice != null) {
        _loadInvoiceForEditing(invoice);
        _barcodeController.clear();
        return;
      }
    }

    // 2. Check for Product
    final product = DatabaseService.products.values.firstWhere(
      (p) => p.barcode == barcode || p.barcodes.contains(barcode),
      orElse: () => Product(
        id: '',
        name: '',
        price: 0,
        cost: 0,
        stockQty: 0,

        isActive: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );

    if (product.id.isNotEmpty) {
      _addProductToCart(product);
      _barcodeController.clear();
    } 
    // If not found, we might want to wait for more input or show error if it was a manual submit
    // But since this is a listener, we should be careful about showing snackbars too often.
    // Ideally, we only show error on explicit submit.
    // For now, let's leave it silent if not found, or check if it was triggered by "Enter" (onSubmitted).
    // The current implementation attaches this to the controller listener, which fires on every keystroke.
    // That's bad for "not found" snackbars.
    // However, the original code had `_barcodeController.addListener(_onBarcodeChanged);`
    // AND `onSubmitted: (_) => _onBarcodeChanged()`.
    // If we use listener, we should only act if we find a match.
    // If we use onSubmitted, we can show error.
    // Let's assume this logic is for exact match.
  }

  void _loadInvoiceForEditing(Invoice invoice) {
    // Debug: Print invoice details
    print('Loading invoice: ${invoice.invoiceNumber}');
    print('Invoice items count: ${invoice.items.length}');
    print('Invoice subTotal: ${invoice.subTotal}');
    print('Invoice grandTotal: ${invoice.grandTotal}');
    print('Invoice items type: ${invoice.items.runtimeType}');
    if (invoice.items.isNotEmpty) {
      print('First item type: ${invoice.items.first.runtimeType}');
    }
    
    // If items are empty but totals exist, there might be a deserialization issue
    // Try to get the invoice again directly from database
    final freshInvoice = DatabaseService.invoices.get(invoice.id);
    final invoiceToLoad = freshInvoice ?? invoice;
    
    print('Fresh invoice items count: ${invoiceToLoad.items.length}');
    print('Fresh invoice items type: ${invoiceToLoad.items.runtimeType}');
    
    // Debug: Check what's actually in fields[4] if we could access it
    // Try to read raw data from Hive box
    try {
      final box = DatabaseService.invoices;
      final rawData = box.get(invoice.id);
      if (rawData != null) {
        print('Raw invoice items: ${rawData.items}');
        print('Raw invoice items length: ${rawData.items.length}');
        print('Raw invoice items runtimeType: ${rawData.items.runtimeType}');
      }
    } catch (e) {
      print('Error reading raw invoice: $e');
    }
    
    if (invoiceToLoad.items.isEmpty && invoiceToLoad.grandTotal > 0) {
      // Items might be lost during serialization - show warning but still allow edit
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Warning: Invoice ${invoiceToLoad.invoiceNumber} items may not be loaded correctly. Grand Total: ${invoiceToLoad.grandTotal}'),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 5),
        ),
      );
    }

    setState(() {
      _editingInvoice = invoiceToLoad;
      _cartItems.clear();
      // Create copies of invoice items to ensure independent instances
      if (invoiceToLoad.items.isNotEmpty) {
        _cartItems.addAll(invoiceToLoad.items.map((item) => item.copyWith()));
      }
      
      // Load Customer
      if (invoiceToLoad.customerId != null) {
        _selectedCustomer = DatabaseService.customers.get(invoiceToLoad.customerId);
      } else {
        _selectedCustomer = null;
      }

      // Load Installment info
      _nextDueDate = invoiceToLoad.nextDueDate;
      _isInstallment = invoiceToLoad.nextDueDate != null;

      // Reset controllers
      _qtyControllers.clear();
      _discountControllers.clear();
      _discountIsPercentage.clear();
      
      // Initialize controllers for loaded items
      for (int i = 0; i < _cartItems.length; i++) {
        _qtyControllers[i] = TextEditingController(text: _cartItems[i].qty.toStringAsFixed(0));
        _discountControllers[i] = TextEditingController(
          text: _cartItems[i].discountPerItem > 0 
            ? _cartItems[i].discountPerItem.toStringAsFixed(2) 
            : ''
        );
      }

      // Clear payment rows to allow new payments or adjustments
      _paymentRows.clear();
      _addPaymentRow();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Editing Invoice: ${invoiceToLoad.invoiceNumber}${invoiceToLoad.items.isEmpty ? " (No items found)" : " (${invoiceToLoad.items.length} items)"}'),
        backgroundColor: invoiceToLoad.items.isEmpty ? Colors.orange : Colors.blue,
      ),
    );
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

  void _removePaymentRow(int index) {
    if (_paymentRows.length > 1) {
      setState(() {
        _amountControllers[index]?.dispose();
        _cardReceiptControllers[index]?.dispose();
        _chequeNoControllers[index]?.dispose();
        _amountControllers.remove(index);
        _cardReceiptControllers.remove(index);
        _chequeNoControllers.remove(index);
        _paymentRows.removeAt(index);
        final newAmountControllers = <int, TextEditingController>{};
        final newCardReceiptControllers = <int, TextEditingController>{};
        final newChequeNoControllers = <int, TextEditingController>{};
        for (int i = 0; i < _paymentRows.length; i++) {
          if (_amountControllers.containsKey(i + 1)) {
            newAmountControllers[i] = _amountControllers[i + 1]!;
            newCardReceiptControllers[i] = _cardReceiptControllers[i + 1]!;
            newChequeNoControllers[i] = _chequeNoControllers[i + 1]!;
          } else {
            newAmountControllers[i] = TextEditingController();
            newCardReceiptControllers[i] = TextEditingController();
            newChequeNoControllers[i] = TextEditingController();
          }
        }
        _amountControllers.clear();
        _cardReceiptControllers.clear();
        _chequeNoControllers.clear();
        _amountControllers.addAll(newAmountControllers);
        _cardReceiptControllers.addAll(newCardReceiptControllers);
        _chequeNoControllers.addAll(newChequeNoControllers);
      });
    }
  }

  Map<String, double> _calculateTotals() {
    return InvoiceService.calculateTotals(_cartItems);
  }

  Future<void> _completeSale() async {
    if (_cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cart is empty')),
      );
      return;
    }

    final totals = _calculateTotals();
    final grandTotal = totals['grandTotal']!;
    
    // Calculate total paid from CURRENT payment rows
    final currentSessionPaid = _paymentRows.fold<double>(
      0,
      (sum, row) => sum + (row.amount ?? 0),
    );

    // Validation
    if (!_isInstallment) {
      // For non-installment, we usually expect full payment OR we treat it as 'partial' status automatically?
      // The original code enforced full payment for non-installment.
      // "Full payment required or enable Installment"
      // But if we are editing, maybe we just want to update?
      // Let's stick to the rule: if not installment, remaining must be 0.
      // However, for editing, the "remaining" calculation is tricky.
      // If we are editing, `grandTotal` might have changed.
      // If `_editingInvoice` exists, we have `previousPaid`.
      // So `totalPaidSoFar = previousPaid + currentSessionPaid`.
      // `remaining = grandTotal - totalPaidSoFar`.
      
      double totalPaidSoFar = currentSessionPaid;
      if (_editingInvoice != null) {
        totalPaidSoFar += _editingInvoice!.paidAmount;
      }
      
      final remaining = grandTotal - totalPaidSoFar;
      
      if (remaining > 0.01) { // Tolerance
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Full payment required or enable Installment')),
        );
        return;
      }
    }

    Invoice invoice;
    
    if (_editingInvoice != null) {
      // Update existing
      final double previousPaid = _editingInvoice!.paidAmount;
      final double newTotalPaid = previousPaid + currentSessionPaid;
      final double newRemaining = grandTotal - newTotalPaid;
      
      final itemsList = List<InvoiceItem>.from(_cartItems.map((item) => item.copyWith()));
      
      print('Updating invoice with ${itemsList.length} items');
      
      invoice = _editingInvoice!.copyWith(
        items: itemsList,
        customerId: _selectedCustomer?.id,
        subTotal: totals['subTotal']!,
        discountTotal: totals['discountTotal']!,
        grandTotal: grandTotal,
        paidAmount: newTotalPaid,
        remainingBalance: newRemaining,
        status: newRemaining <= 0.01 ? 'paid' : 'partial',
        nextDueDate: _isInstallment ? _nextDueDate : null,
        updatedAt: DateTime.now(),
        synced: false,
      );
      
      DatabaseService.invoices.put(invoice.id, invoice);
      
      // Verify items were saved
      final savedInvoice = DatabaseService.invoices.get(invoice.id);
      if (savedInvoice != null) {
        print('Verification: Updated invoice has ${savedInvoice.items.length} items');
        if (savedInvoice.items.isEmpty && itemsList.isNotEmpty) {
          print('ERROR: Items were not saved correctly! Retrying...');
          // Try to save again with explicit list
          final retryInvoice = invoice.copyWith(items: itemsList);
          DatabaseService.invoices.put(retryInvoice.id, retryInvoice);
        }
      }
      
      // Revert old stock
      for (final item in _editingInvoice!.items) {
        final product = DatabaseService.products.get(item.productId);
        if (product != null) {
          final updatedProduct = product.copyWith(
            stockQty: product.stockQty + item.qty,
            updatedAt: DateTime.now(),
            synced: false,
          );
          DatabaseService.products.put(product.id, updatedProduct);
        }
      }
      
    } else {
      // Create New
      final invoiceId = const Uuid().v4();
      final invoiceNumber = InvoiceService.generateInvoiceNumber();
      final remaining = grandTotal - currentSessionPaid;
      
      final itemsList = List<InvoiceItem>.from(_cartItems.map((item) => item.copyWith()));
      
      print('Saving invoice with ${itemsList.length} items');
      for (var item in itemsList) {
        print('  Item: ${item.name}, Qty: ${item.qty}, Price: ${item.unitPrice}');
      }
      
      invoice = Invoice(
        id: invoiceId,
        invoiceNumber: invoiceNumber,
        customerId: _selectedCustomer?.id,
        date: DateTime.now(),
        items: itemsList,
        subTotal: totals['subTotal']!,
        discountTotal: totals['discountTotal']!,
        grandTotal: grandTotal,
        paidAmount: currentSessionPaid,
        remainingBalance: remaining,
        status: remaining <= 0.01 ? 'paid' : 'partial',
        nextDueDate: _isInstallment ? _nextDueDate : null,
        barcode: invoiceNumber,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        synced: false,
      );
      
      DatabaseService.invoices.put(invoice.id, invoice);
      
      // Verify items were saved
      final savedInvoice = DatabaseService.invoices.get(invoice.id);
      if (savedInvoice != null) {
        print('Verification: Saved invoice has ${savedInvoice.items.length} items');
        if (savedInvoice.items.isEmpty && itemsList.isNotEmpty) {
          print('ERROR: Items were not saved correctly!');
          // Try to save again with explicit list
          final retryInvoice = invoice.copyWith(items: itemsList);
          DatabaseService.invoices.put(retryInvoice.id, retryInvoice);
        }
      }
    }
    
    // Deduct Stock (for new/updated items)
    for (final item in _cartItems) {
      final product = DatabaseService.products.get(item.productId);
      if (product != null) {
        final updatedProduct = product.copyWith(
          stockQty: product.stockQty - item.qty,
          updatedAt: DateTime.now(),
          synced: false,
        );
        DatabaseService.products.put(product.id, updatedProduct);
      }
    }

    // Handle Credit Notes if used
    for (final row in _paymentRows) {
      if (row.method == 'credit' && row.creditNoteId != null && row.amount != null) {
        final creditNote = DatabaseService.creditNotes.get(row.creditNoteId!);
        if (creditNote != null) {
          final updatedCreditNote = creditNote.copyWith(
            usedAmount: creditNote.usedAmount + row.amount!,
            remainingCredit: creditNote.remainingCredit - row.amount!,
            status: (creditNote.remainingCredit - row.amount!) <= 0.01 ? 'CLOSED' : 'PARTIAL',
            updatedAt: DateTime.now(),
            synced: false,
          );
          DatabaseService.creditNotes.put(updatedCreditNote.id, updatedCreditNote);
        }
      }
    }

    // Create payment and cash flow records for this session's payments
    final effectivePayments = _paymentRows
        .where((row) => row.method != null && (row.amount ?? 0) > 0)
        .toList();

    final now = DateTime.now();

    for (final row in effectivePayments) {
      final payment = Payment(
        id: const Uuid().v4(),
        invoiceId: invoice.id,
        date: now,
        method: row.method!,
        amount: row.amount!,
        cardReceiptNo: row.cardReceiptNo,
        chequeNo: row.chequeNo,
        remarks: row.remarks,
        creditNoteId: row.creditNoteId,
        createdAt: now,
        updatedAt: now,
        synced: false,
      );

      DatabaseService.payments.put(payment.id, payment);

      final cashFlow = CashFlow(
        id: const Uuid().v4(),
        date: now,
        type: 'SALE',
        amount: row.amount!,
        paymentMethod: row.method!,
        invoiceId: invoice.id,
        returnId: null,
        description: 'Sale - Invoice ${invoice.invoiceNumber}',
        createdAt: now,
        updatedAt: now,
        synced: false,
      );

      DatabaseService.cashFlow.put(cashFlow.id, cashFlow);
    }

    // Print Receipt
    if (mounted) {
      await _showPrintOptionsDialog(invoice, _selectedCustomer);
    
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_editingInvoice != null ? 'Invoice updated successfully' : 'Sale completed successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }

      // Clear Cart
      setState(() {
        _cartItems.clear();
        _selectedCustomer = null;
        _paymentRows.clear();
        _addPaymentRow();
        _isInstallment = false;
        _nextDueDate = null;
        _editingInvoice = null;
        _qtyControllers.clear();
        _discountControllers.clear();
        _discountIsPercentage.clear();
        _amountControllers.clear();
        _cardReceiptControllers.clear();
        _chequeNoControllers.clear();
        _addPaymentRow(); // Ensure one empty row
      });

      SyncHelper.triggerSync();
      refreshData(ref);
    }
  }


  Future<void> _showPrintOptionsDialog(
    Invoice invoice,
    Customer? customer,
  ) async {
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
                  Expanded(
                    child: Text(
                      'Receipt Preview (Dot Matrix Format)',
                      style: Theme.of(context).textTheme.titleLarge,
                      overflow: TextOverflow.ellipsis,
                    ),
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
                    border: Border.all(color: Theme.of(context).dividerColor),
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
                  ElevatedButton(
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
                              const Text('How many copies would you like to print?'),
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
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.print),
                        SizedBox(width: 4),
                        Flexible(
                          child: Text('Print', overflow: TextOverflow.ellipsis, maxLines: 1),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _addProductToCart(Product product) {
    final index = _cartItems.indexWhere((item) => item.productId == product.id);
    if (index >= 0) {
      final currentItem = _cartItems[index];
      if (currentItem.qty < product.stockQty) {
        _updateCartItemQty(index, currentItem, currentItem.qty + 1);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Not enough stock for ${product.name}')),
        );
      }
    } else {
      if (product.stockQty > 0) {
        setState(() {
          final newItem = InvoiceItem(
            productId: product.id,
            name: product.name,
            qty: 1,
            unitPrice: product.price,
            discountPerItem: 0,
            totalAfterDiscount: product.price,
            warrantyMonths: product.warrantyMonths,
          );
          _cartItems.add(newItem);
          final i = _cartItems.length - 1;
          _qtyControllers[i] = TextEditingController(text: '1');
          _discountControllers[i] = TextEditingController(text: '0');
          _discountIsPercentage[i] = false;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Out of stock: ${product.name}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totals = _calculateTotals();

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Top Fixed Height Row: Barcode & Product Search
            SizedBox(
              height: 80,
              child: Row(
                children: [
                  // Barcode Input
                  Expanded(
                    flex: 2,
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      margin: EdgeInsets.zero,
                      child: Row(
                        children: [
                          const Icon(Icons.qr_code_scanner),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _barcodeController,
                              decoration: const InputDecoration(
                                hintText: 'Scan barcode / Invoice',
                                border: InputBorder.none,
                                isDense: true,
                              ),
                              onSubmitted: (_) => _onBarcodeChanged(),
                              autofocus: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Product Search
                  Expanded(
                    flex: 3,
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      margin: EdgeInsets.zero,
                      child: Row(
                        children: [
                          const Icon(Icons.search),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Autocomplete<Product>(
                              optionsBuilder: (textEditingValue) {
                                if (textEditingValue.text.isEmpty) {
                                  return const Iterable<Product>.empty();
                                }
                                final query = textEditingValue.text.toLowerCase();
                                return DatabaseService.products.values.where((p) =>
                                    p.isActive &&
                                    (p.name.toLowerCase().contains(query) ||
                                        (p.barcode?.toLowerCase().contains(query) ?? false)));
                              },
                              displayStringForOption: (product) => product.name,
                              onSelected: _addProductToCart,
                              fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                                return TextField(
                                  controller: controller,
                                  focusNode: focusNode,
                                  decoration: const InputDecoration(
                                    hintText: 'Search product by name or code...',
                                    border: InputBorder.none,
                                    isDense: true,
                                  ),
                                  onSubmitted: (_) => onFieldSubmitted(),
                                );
                              },
                              optionsViewBuilder: (context, onSelected, options) {
                                return Align(
                                  alignment: Alignment.topLeft,
                                  child: Material(
                                    elevation: 4,
                                    borderRadius: BorderRadius.circular(8),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(maxHeight: 300, maxWidth: 600),
                                      child: ListView.builder(
                                        padding: EdgeInsets.zero,
                                        shrinkWrap: true,
                                        itemCount: options.length,
                                        itemBuilder: (context, index) {
                                          final product = options.elementAt(index);
                                          return ListTile(
                                            title: Text(product.name),
                                            subtitle: Text(
                                              '${NumberFormat.currency(symbol: 'Rs. ').format(product.price)} | Stock: ${product.stockQty.toStringAsFixed(0)}',
                                            ),
                                            onTap: () => onSelected(product),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 12),

            // Main Content Area
            Expanded(
              child: Column(
                children: [
                  if (_editingInvoice != null)
                    Container(
                      width: double.infinity,
                      color: Colors.orange.shade100,
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                      child: Row(
                        children: [
                          const Icon(Icons.edit, color: Colors.orange),
                          const SizedBox(width: 8),
                          Text(
                            'Editing Invoice: ${_editingInvoice!.invoiceNumber}',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _editingInvoice = null;
                                _cartItems.clear();
                                _selectedCustomer = null;
                                _paymentRows.clear();
                                _addPaymentRow();
                                _isInstallment = false;
                                _nextDueDate = null;
                              });
                            },
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.close, color: Colors.deepOrange),
                                SizedBox(width: 4),
                                Flexible(
                                  child: Text('Cancel Edit', 
                                    style: TextStyle(color: Colors.deepOrange),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Column - Cart Items (60-65%)
                        Expanded(
                          flex: 6,
                          child: AppCard(
                            margin: const EdgeInsets.only(right: 16, bottom: 16, left: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const AppSectionTitle(title: 'Cart Items'),
                                const SizedBox(height: 16),
                                // Fixed Header
                                Container(
                                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Row(
                                    children: [
                                      Expanded(flex: 4, child: Text('Item', style: TextStyle(fontWeight: FontWeight.bold))),
                                      Expanded(flex: 2, child: Text('Qty', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.center)),
                                      Expanded(flex: 2, child: Text('Price', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
                                      Expanded(flex: 2, child: Text('Discount', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
                                      Expanded(flex: 2, child: Text('Total', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
                                      SizedBox(width: 40), // For delete icon
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                // Scrollable List
                                Expanded(
                                  child: _cartItems.isEmpty
                                      ? Center(
                                          child: Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.shopping_cart_outlined,
                                                size: 48,
                                                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
                                              ),
                                              const SizedBox(height: 16),
                                              Text(
                                                'Cart is empty',
                                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                                                    ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : ListView.separated(
                                          itemCount: _cartItems.length,
                                          separatorBuilder: (context, index) => const Divider(height: 1),
                                          itemBuilder: (context, index) => _buildCartRow(index, _cartItems[index]),
                                        ),
                                ),
                                const Divider(),
                                _buildTotals(totals),
                              ],
                            ),
                          ),
                        ),
                        // Right Column - Customer, Payment, Actions (35-40%)
                        Expanded(
                          flex: 4,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              return SingleChildScrollView(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                                  child: IntrinsicHeight(
                                    child: Column(
                                      children: [
                                        // Customer Card
                                        AppCard(
                                          margin: EdgeInsets.zero,
                                          padding: const EdgeInsets.all(12),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('Customer', style: Theme.of(context).textTheme.titleMedium),
                                        TextButton(
                                          onPressed: () async {
                                            final result = await showDialog<Customer>(
                                              context: context,
                                              builder: (context) => const Dialog(
                                                child: CustomerManagementScreen(isSelectionMode: true),
                                              ),
                                            );
                                            if (result != null) {
                                              setState(() {
                                                _selectedCustomer = result;
                                              });
                                            }
                                          },
                                          style: TextButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(horizontal: 8),
                                            minimumSize: Size.zero,
                                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.add, size: 16),
                                              SizedBox(width: 4),
                                              Flexible(
                                                child: Text('New', overflow: TextOverflow.ellipsis),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    if (_selectedCustomer != null)
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.2),
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5)),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    _selectedCustomer!.companyName,
                                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                                  ),
                                                  Text(
                                                    'Sales Person: ${_selectedCustomer!.salesPersonName}',
                                                    style: Theme.of(context).textTheme.bodySmall,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.close, size: 18),
                                              onPressed: () {
                                                setState(() {
                                                  _selectedCustomer = null;
                                                });
                                              },
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                            ),
                                          ],
                                        ),
                                      )
                                    else
                                      Autocomplete<Customer>(
                                        optionsBuilder: (textEditingValue) {
                                          if (textEditingValue.text.isEmpty) {
                                            return const Iterable<Customer>.empty();
                                          }
                                          final query = textEditingValue.text.toLowerCase();
                                          return DatabaseService.customers.values.where((c) =>
                                              c.companyName.toLowerCase().contains(query) ||
                                              c.salesPersonName.toLowerCase().contains(query));
                                        },
                                        displayStringForOption: (customer) =>
                                            '${customer.companyName} - ${customer.salesPersonName}',
                                        onSelected: (customer) {
                                          setState(() {
                                            _selectedCustomer = customer;
                                          });
                                        },
                                        fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                                          return TextField(
                                            controller: controller,
                                            focusNode: focusNode,
                                            decoration: const InputDecoration(
                                              labelText: 'Search Customer',
                                              hintText: 'Company or Sales Person',
                                              isDense: true,
                                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                              border: OutlineInputBorder(),
                                              prefixIcon: Icon(Icons.search, size: 20),
                                            ),
                                            onSubmitted: (_) => onFieldSubmitted(),
                                          );
                                        },
                                        optionsViewBuilder: (context, onSelected, options) {
                                          return Align(
                                            alignment: Alignment.topLeft,
                                            child: Material(
                                              elevation: 4,
                                              borderRadius: BorderRadius.circular(8),
                                              child: ConstrainedBox(
                                                constraints: const BoxConstraints(maxHeight: 300, maxWidth: 400),
                                                child: ListView.builder(
                                                  padding: EdgeInsets.zero,
                                                  shrinkWrap: true,
                                                  itemCount: options.length,
                                                  itemBuilder: (context, index) {
                                                    final customer = options.elementAt(index);
                                                    return ListTile(
                                                      title: Text(customer.companyName),
                                                      subtitle: Text('Sales Person: ${customer.salesPersonName}'),
                                                      onTap: () => onSelected(customer),
                                                    );
                                                  },
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                  ],
                                ),
                              ),
                                        const SizedBox(height: 16),
                                        // Payment Card
                                        AppCard(
                                          margin: EdgeInsets.zero,
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Row(
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  const AppSectionTitle(title: 'Payment'),
                                                  TextButton(
                                                    onPressed: _addPaymentRow,
                                                    style: TextButton.styleFrom(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                                      minimumSize: Size.zero,
                                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                    ),
                                                    child: const Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(Icons.add, size: 16),
                                                        SizedBox(width: 4),
                                                        Flexible(
                                                          child: Text('Add Payment', overflow: TextOverflow.ellipsis),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 8),
                                              // Payment Rows List
                                              ..._paymentRows.asMap().entries.map((entry) =>  
                                                _buildPaymentRow(entry.key, entry.value)
                                              ),
                                              const Divider(),
                                              // Installment / Part Payment Option
                                               // Replace your SwitchListTile with this:
InkWell(
  onTap: () {
    // Allows tapping the whole row to toggle
    setState(() {
      _isInstallment = !_isInstallment;
      if (_isInstallment && _nextDueDate == null) {
        _nextDueDate = DateTime.now().add(const Duration(days: 30));
      }
    });
  },
  child: Padding(
    padding: const EdgeInsets.symmetric(vertical: 4.0), // Adjust vertical spacing
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Allow Part Payment',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        Transform.scale(
          scale: 0.7, // <--- Adjust this (0.5 to 0.9) to resize the switch
          child: Switch(
            value: _isInstallment,
            onChanged: (value) {
              setState(() {
                _isInstallment = value;
                if (_isInstallment && _nextDueDate == null) {
                  _nextDueDate = DateTime.now().add(const Duration(days: 30));
                }
              });
            },
            // Optional: Remove default material padding to make it tighter
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, 
          ),
        ),
      ],
    ),
  ),
),
                                              if (_isInstallment)
                                                Padding(
                                                  padding: const EdgeInsets.only(bottom: 8.0),
                                                  child: InkWell(
                                                    onTap: () async {
                                                      final date = await showDatePicker(
                                                        context: context,
                                                        initialDate: _nextDueDate ?? DateTime.now().add(const Duration(days: 30)),
                                                        firstDate: DateTime.now(),
                                                        lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                                                      );
                                                      if (date != null) {
                                                        setState(() => _nextDueDate = date);
                                                      }
                                                    },
                                                    child: InputDecorator(
                                                      decoration: const InputDecoration(
                                                        labelText: 'Due Date',
                                                        border: OutlineInputBorder(),
                                                        isDense: true,
                                                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                                        suffixIcon: Icon(Icons.calendar_today, size: 18),
                                                      ),
                                                      child: Text(
                                                        _nextDueDate != null 
                                                          ? DateFormat('yyyy-MM-dd').format(_nextDueDate!) 
                                                          : 'Select Date',
                                                        style: const TextStyle(fontSize: 14),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              const Divider(),
                                              // Payment Totals
                                              _buildPaymentTotals(totals),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        // Action Buttons
                                        SizedBox(
                                          width: double.infinity,
                                          child: ElevatedButton(
                                            onPressed: _completeSale,
                                            style: ElevatedButton.styleFrom(
                                              padding: const EdgeInsets.symmetric(vertical: 16),
                                              backgroundColor: Theme.of(context).primaryColor,
                                              foregroundColor: Colors.white,
                                            ),
                                            child: const Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.check_circle),
                                                SizedBox(width: 8),
                                                Flexible(
                                                  child: Text('Complete Sale & Print', overflow: TextOverflow.ellipsis, maxLines: 1),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: OutlinedButton(
                                                onPressed: () {
                                                  setState(() {
                                                    _cartItems.clear();
                                                    _paymentRows.clear();
                                                    _addPaymentRow();
                                                    _selectedCustomer = null;
                                                    _isInstallment = false;
                                                  });
                                                },
                                                child: const Row(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(Icons.clear, size: 16),
                                                    SizedBox(width: 4),
                                                    Flexible(
                                                      child: Text('Clear', overflow: TextOverflow.ellipsis, maxLines: 1),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: OutlinedButton(
                                                onPressed: () {
                                                  Navigator.push(
                                                    context,
                                                    MaterialPageRoute(builder: (_) => const SalesHistoryScreen()),
                                                  );
                                                },
                                                child: const Row(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(Icons.history, size: 16),
                                                    SizedBox(width: 4),
                                                    Flexible(
                                                      child: Text('History', overflow: TextOverflow.ellipsis, maxLines: 1),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartRow(int index, InvoiceItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const SizedBox(width: 8),
          // Item Name
          Expanded(
            flex: 4,
            child: Text(
              item.name,
              style: Theme.of(context).textTheme.bodyMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Qty
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                InkWell(
                  onTap: () {
                    if (item.qty > 1) {
                      _updateCartItemQty(index, item, item.qty - 1);
                    } else {
                      _removeCartItem(index);
                    }
                  },
                  child: const Icon(Icons.remove_circle_outline, size: 16),
                ),
                const SizedBox(width: 4),
                Text(
                  item.qty.toStringAsFixed(0),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(width: 4),
                InkWell(
                  onTap: () {
                    final product = DatabaseService.products.get(item.productId);
                    if (product != null && item.qty < product.stockQty) {
                      _updateCartItemQty(index, item, item.qty + 1);
                    }
                  },
                  child: const Icon(Icons.add_circle_outline, size: 16),
                ),
              ],
            ),
          ),
          // Price
          Expanded(
            flex: 2,
            child: Text(
              NumberFormat.currency(symbol: '', decimalDigits: 2).format(item.unitPrice),
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          // Discount
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                SizedBox(
                  width: 50,
                  child: TextField(
                    key: ValueKey('discount_$index'),
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                      border: UnderlineInputBorder(),
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    controller: _discountControllers[index] ??= TextEditingController(
                      text: item.discountPerItem > 0 ? item.discountPerItem.toStringAsFixed(2) : '',
                    ),
                    onChanged: (value) => _updateDiscount(index, item, value),
                  ),
                ),
                const SizedBox(width: 2),
                InkWell(
                  onTap: () {
                    setState(() {
                      _discountIsPercentage[index] = !(_discountIsPercentage[index] ?? false);
                      // Re-calculate discount based on new type
                      _updateDiscount(index, item, _discountControllers[index]?.text ?? '0');
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      (_discountIsPercentage[index] ?? false) ? '%' : 'Rs',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Total
          Expanded(
            flex: 2,
            child: Text(
              NumberFormat.currency(symbol: '', decimalDigits: 2).format(item.totalAfterDiscount),
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          // Delete
          SizedBox(
            width: 40,
            child: IconButton(
              icon: const Icon(Icons.delete_outline, size: 18),
              color: Colors.red,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () => _removeCartItem(index),
            ),
          ),
        ],
      ),
    );
  }

  void _updateCartItemQty(int index, InvoiceItem item, double newQty) {
    setState(() {
      _cartItems[index] = item.copyWith(
        qty: newQty,
        totalAfterDiscount: (item.unitPrice - item.discountPerItem) * newQty,
      );
      _qtyControllers[index]?.text = newQty.toStringAsFixed(0);
    });
  }

  void _removeCartItem(int index) {
    setState(() {
      _discountControllers[index]?.dispose();
      _discountControllers.remove(index);
      _qtyControllers[index]?.dispose();
      _qtyControllers.remove(index);
      _discountIsPercentage.remove(index);
      _cartItems.removeAt(index);
    });
  }

  void _updateDiscount(int index, InvoiceItem item, String value) {
    final discountValue = double.tryParse(value) ?? 0;
    final isPercentage = _discountIsPercentage[index] ?? false;
    final discount = isPercentage ? (item.unitPrice * discountValue / 100) : discountValue;
    
    setState(() {
      _cartItems[index] = item.copyWith(
        discountPerItem: discount,
        totalAfterDiscount: (item.unitPrice - discount) * item.qty,
      );
    });
  }

  Widget _buildTotals(Map<String, double> totals) {
    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.5),
      ),
      child: Column(
        children: [
          _buildTotalRow('Subtotal', totals['subTotal']!),
          const SizedBox(height: 4),
          _buildTotalRow('Discount', -totals['discountTotal']!),
          const Divider(),
          _buildTotalRow('Grand Total', totals['grandTotal']!, isBold: true),
        ],
      ),
    );
  }

  Widget _buildTotalRow(String label, double amount, {bool isBold = false, Color? textColor}) {
    final style = (isBold
            ? Theme.of(context).textTheme.titleMedium
            : Theme.of(context).textTheme.bodyMedium)
        ?.copyWith(
      fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      color: textColor,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: style,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          NumberFormat.currency(symbol: 'Rs. ').format(amount),
          style: style,
        ),
      ],
    );
  }

  Widget _buildPaymentTotals(Map<String, double> totals) {
    final grandTotal = totals['grandTotal']!;
    final totalPayment = _paymentRows.fold<double>(
      0,
      (sum, row) => sum + (row.amount ?? 0),
    );
    final remaining = grandTotal - totalPayment;

    return Column(
      children: [
        _buildTotalRow('Grand Total', grandTotal),
        const SizedBox(height: 4),
        _buildTotalRow('Total Payment', totalPayment),
        const SizedBox(height: 4),
        _buildTotalRow(
          _isInstallment ? 'Balance Due' : 'Remaining',
          remaining,
          isBold: remaining.abs() > 0.01,
          textColor: remaining > 0.01 ? Colors.red : null,
        ),
      ],
    );
  }

  Widget _buildPaymentRow(int index, PaymentRow row) {
    // Ensure controllers exist for this index
    if (!_amountControllers.containsKey(index)) {
      _amountControllers[index] = TextEditingController(text: row.amount?.toString() ?? '');
    }
    if (!_cardReceiptControllers.containsKey(index)) {
      _cardReceiptControllers[index] = TextEditingController(text: row.cardReceiptNo ?? '');
    }
    if (!_chequeNoControllers.containsKey(index)) {
      _chequeNoControllers[index] = TextEditingController(text: row.chequeNo ?? '');
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Method
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<String>(
              value: row.method,
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                border: OutlineInputBorder(),
              ),
              isExpanded: true,
              items: const [
                DropdownMenuItem(
                  value: 'cash', 
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text('Cash', style: TextStyle(fontSize: 13))),
                ),
                DropdownMenuItem(
                  value: 'card', 
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text('Card', style: TextStyle(fontSize: 13))),
                ),
                DropdownMenuItem(
                  value: 'cheque', 
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text('Cheque', style: TextStyle(fontSize: 13))),
                ),
                DropdownMenuItem(
                  value: 'credit', 
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text('Credit', style: TextStyle(fontSize: 13))),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  row.method = value;
                  if (value == 'credit') {
                    if (_selectedCustomer != null) {
                      final creditNotes = DatabaseService.creditNotes.values
                          .where((cn) =>
                              cn.customerId == _selectedCustomer!.id &&
                              cn.status == 'OPEN')
                          .toList();
                      if (creditNotes.isNotEmpty) {
                        row.creditNoteId = creditNotes.first.id;
                        row.amount = creditNotes.first.remainingCredit;
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          final controller = _amountControllers[index];
                          if (controller != null && mounted) {
                            controller.text = row.amount?.toString() ?? '';
                          }
                        });
                      }
                    }
                  }
                });
              },
            ),
          ),
          const SizedBox(width: 8),
          // Amount
          Expanded(
            flex: 2,
            child: TextField(
              key: ValueKey('amount_$index'),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                border: OutlineInputBorder(),
                hintText: '0.00',
              ),
              style: const TextStyle(fontSize: 13),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              controller: _amountControllers[index],
              onChanged: (value) {
                setState(() {
                  row.amount = double.tryParse(value);
                });
              },
            ),
          ),
          const SizedBox(width: 8),
          // Extra (Card/Cheque No)
          Expanded(
            flex: 2,
            child: row.method == 'card'
                ? TextField(
                    key: ValueKey('card_$index'),
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      border: OutlineInputBorder(),
                      hintText: 'Receipt No',
                    ),
                    style: const TextStyle(fontSize: 13),
                    controller: _cardReceiptControllers[index],
                    onChanged: (value) => row.cardReceiptNo = value,
                  )
                : row.method == 'cheque'
                    ? TextField(
                        key: ValueKey('cheque_$index'),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                          border: OutlineInputBorder(),
                          hintText: 'Cheque No',
                        ),
                        style: const TextStyle(fontSize: 13),
                        controller: _chequeNoControllers[index],
                        onChanged: (value) => row.chequeNo = value,
                      )
                    : const SizedBox(),
          ),
          // Delete
          SizedBox(
            width: 32,
            child: IconButton(
              icon: const Icon(Icons.remove_circle_outline, size: 18),
              color: Colors.red,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () => _removePaymentRow(index),
            ),
          ),
        ],
      ),
    );
  }
}
