import 'package:uuid/uuid.dart';
import '../models/invoice.dart';
import '../models/invoice_item.dart';
import '../models/payment.dart';
import '../models/cash_flow.dart';
import 'database_service.dart';

class InvoiceService {
  static const _uuid = Uuid();

  // Calculate totals for cart items
  static Map<String, double> calculateTotals(List<InvoiceItem> items) {
    double subTotal = 0;
    double discountTotal = 0;

    for (final item in items) {
      final lineTotal = item.unitPrice * item.qty;
      final discount = item.discountPerItem * item.qty;
      subTotal += lineTotal;
      discountTotal += discount;
    }

    final grandTotal = subTotal - discountTotal;

    return {
      'subTotal': subTotal,
      'discountTotal': discountTotal,
      'grandTotal': grandTotal,
    };
  }

  // Generate invoice number
  static String generateInvoiceNumber() {
    final now = DateTime.now();
    final dateStr =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final count = DatabaseService.invoices.values
        .where((inv) => inv.invoiceNumber.startsWith(dateStr))
        .length;
    return '$dateStr-${(count + 1).toString().padLeft(4, '0')}';
  }

  // Generate barcode for invoice
  static String generateBarcode() {
    return _uuid.v4();
  }

  // Create invoice with payments
  static Future<Invoice> createInvoice({
    required String? customerId,
    required List<InvoiceItem> items,
    required List<PaymentInput> payments,
    required DateTime? nextDueDate,
    required bool isInstallment,
  }) async {
    final totals = calculateTotals(items);
    final now = DateTime.now();

    // Calculate paid amount from payments
    final paidAmount = payments.fold<double>(
      0,
      (sum, payment) => sum + payment.amount,
    );

    final remainingBalance = totals['grandTotal']! - paidAmount;

    // Determine status
    String status;
    if (remainingBalance <= 0) {
      status = 'PAID';
    } else if (paidAmount > 0) {
      status = 'PARTIAL';
    } else {
      status = 'UNPAID';
    }

    // Calculate warranty end dates for items
    final itemsWithWarranty = items.map((item) {
      DateTime? warrantyEndDate;
      if (item.warrantyMonths > 0) {
        warrantyEndDate = DateTime(
          now.year,
          now.month + item.warrantyMonths,
          now.day,
        );
      }
      return item.copyWith(warrantyEndDate: warrantyEndDate);
    }).toList();

    final invoice = Invoice(
      id: _uuid.v4(),
      invoiceNumber: generateInvoiceNumber(),
      customerId: customerId,
      date: now,
      items: itemsWithWarranty,
      subTotal: totals['subTotal']!,
      discountTotal: totals['discountTotal']!,
      grandTotal: totals['grandTotal']!,
      paidAmount: paidAmount,
      remainingBalance: remainingBalance,
      status: status,
      nextDueDate: isInstallment ? nextDueDate : null,
      barcode: generateBarcode(),
      createdAt: now,
      updatedAt: now,
      synced: false,
    );

    // Save invoice
    await DatabaseService.invoices.put(invoice.id, invoice);

    // Create payments
    for (final paymentInput in payments) {
      final payment = Payment(
        id: _uuid.v4(),
        invoiceId: invoice.id,
        date: now,
        method: paymentInput.method,
        amount: paymentInput.amount,
        cardReceiptNo: paymentInput.cardReceiptNo,
        chequeNo: paymentInput.chequeNo,
        remarks: paymentInput.remarks,
        creditNoteId: paymentInput.creditNoteId,
        createdAt: now,
        updatedAt: now,
        synced: false,
      );

      await DatabaseService.payments.put(payment.id, payment);

      // Create cash flow entry
      final cashFlow = CashFlow(
        id: _uuid.v4(),
        date: now,
        type: 'SALE',
        amount: paymentInput.amount,
        paymentMethod: paymentInput.method,
        invoiceId: invoice.id,
        description: 'Sale - Invoice ${invoice.invoiceNumber}',
        createdAt: now,
        updatedAt: now,
        synced: false,
      );

      await DatabaseService.cashFlow.put(cashFlow.id, cashFlow);

      // If credit was used, update credit note
      if (paymentInput.creditNoteId != null) {
        final creditNote = DatabaseService.creditNotes.get(
          paymentInput.creditNoteId!,
        );
        if (creditNote != null) {
          final newUsedAmount = creditNote.usedAmount + paymentInput.amount;
          final newRemainingCredit =
              creditNote.totalCredit - newUsedAmount;
          final newStatus = newRemainingCredit <= 0 ? 'CLOSED' : 'OPEN';

          await DatabaseService.creditNotes.put(
            creditNote.id,
            creditNote.copyWith(
              usedAmount: newUsedAmount,
              remainingCredit: newRemainingCredit,
              status: newStatus,
              updatedAt: now,
            ),
          );
        }
      }
    }

    // Update product stock
    for (final item in items) {
      final product = DatabaseService.products.get(item.productId);
      if (product != null) {
        await DatabaseService.products.put(
          product.id,
          product.copyWith(
            stockQty: product.stockQty - item.qty,
            updatedAt: now,
          ),
        );
      }
    }
    
    // Trigger Firebase sync in background (sync happens in screen after sale is completed)
    // SyncHelper.triggerSync(); // Called from screen

    return invoice;
  }

  // Add payment to existing invoice
  static Future<void> addPayment({
    required String invoiceId,
    required List<PaymentInput> payments,
    required DateTime? nextDueDate,
  }) async {
    final invoice = DatabaseService.invoices.get(invoiceId);
    if (invoice == null) return;

    final now = DateTime.now();
    double totalPayment = 0;

    for (final paymentInput in payments) {
      totalPayment += paymentInput.amount;

      final payment = Payment(
        id: _uuid.v4(),
        invoiceId: invoiceId,
        date: now,
        method: paymentInput.method,
        amount: paymentInput.amount,
        cardReceiptNo: paymentInput.cardReceiptNo,
        chequeNo: paymentInput.chequeNo,
        remarks: paymentInput.remarks,
        creditNoteId: paymentInput.creditNoteId,
        createdAt: now,
        updatedAt: now,
        synced: false,
      );

      await DatabaseService.payments.put(payment.id, payment);

      // Create cash flow entry
      final cashFlow = CashFlow(
        id: _uuid.v4(),
        date: now,
        type: 'INSTALLMENT',
        amount: paymentInput.amount,
        paymentMethod: paymentInput.method,
        invoiceId: invoiceId,
        description: 'Installment - Invoice ${invoice.invoiceNumber}',
        createdAt: now,
        updatedAt: now,
        synced: false,
      );

      await DatabaseService.cashFlow.put(cashFlow.id, cashFlow);

      // Update credit note if used
      if (paymentInput.creditNoteId != null) {
        final creditNote = DatabaseService.creditNotes.get(
          paymentInput.creditNoteId!,
        );
        if (creditNote != null) {
          final newUsedAmount = creditNote.usedAmount + paymentInput.amount;
          final newRemainingCredit =
              creditNote.totalCredit - newUsedAmount;
          final newStatus = newRemainingCredit <= 0 ? 'CLOSED' : 'OPEN';

          await DatabaseService.creditNotes.put(
            creditNote.id,
            creditNote.copyWith(
              usedAmount: newUsedAmount,
              remainingCredit: newRemainingCredit,
              status: newStatus,
              updatedAt: now,
            ),
          );
        }
      }
    }

    // Update invoice
    final newPaidAmount = invoice.paidAmount + totalPayment;
    final newRemainingBalance = invoice.grandTotal - newPaidAmount;
    final newStatus = newRemainingBalance <= 0 ? 'PAID' : 'PARTIAL';

    await DatabaseService.invoices.put(
      invoice.id,
      invoice.copyWith(
        paidAmount: newPaidAmount,
        remainingBalance: newRemainingBalance,
        status: newStatus,
        nextDueDate: newRemainingBalance > 0 ? nextDueDate : null,
        updatedAt: now,
      ),
    );
  }
}

// Payment input model for creating payments
class PaymentInput {
  final String method;
  final double amount;
  final String? cardReceiptNo;
  final String? chequeNo;
  final String? remarks;
  final String? creditNoteId;

  PaymentInput({
    required this.method,
    required this.amount,
    this.cardReceiptNo,
    this.chequeNo,
    this.remarks,
    this.creditNoteId,
  });
}

