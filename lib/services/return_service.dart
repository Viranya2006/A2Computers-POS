import 'package:uuid/uuid.dart';
import '../models/return_record.dart';
import '../models/return_item.dart';
import '../models/invoice.dart';
import '../models/credit_note.dart';
import '../models/cash_flow.dart';
import 'database_service.dart';

class ReturnService {
  static const _uuid = Uuid();

  // Process return
  static Future<ReturnRecord> processReturn({
    required String invoiceId,
    required String customerId,
    required List<ReturnItem> itemsReturned,
    required String refundType, // "cash" | "credit" | "mixed"
    required double cashRefundAmount,
    required double creditRefundAmount,
    String? notes,
  }) async {
    final invoice = DatabaseService.invoices.get(invoiceId);
    if (invoice == null) {
      throw Exception('Invoice not found');
    }

    final now = DateTime.now();
    final totalRefundAmount = cashRefundAmount + creditRefundAmount;
    String? creditNoteId;

    // Create credit note if credit refund is involved
    if (creditRefundAmount > 0) {
      final creditNote = CreditNote(
        id: _uuid.v4(),
        customerId: customerId,
        sourceInvoiceId: invoiceId,
        date: now,
        totalCredit: creditRefundAmount,
        usedAmount: 0,
        remainingCredit: creditRefundAmount,
        status: 'OPEN',
        createdAt: now,
        updatedAt: now,
        synced: false,
      );

      creditNoteId = creditNote.id;
      await DatabaseService.creditNotes.put(creditNote.id, creditNote);
    }

    // Create return record
    final returnRecord = ReturnRecord(
      id: _uuid.v4(),
      invoiceId: invoiceId,
      customerId: customerId,
      date: now,
      itemsReturned: itemsReturned,
      refundType: refundType,
      refundAmount: totalRefundAmount,
      creditNoteId: creditNoteId,
      notes: notes,
      createdAt: now,
      updatedAt: now,
      synced: false,
    );

    await DatabaseService.returns.put(returnRecord.id, returnRecord);

    // Create cash flow entry for cash refund
    if (cashRefundAmount > 0) {
      final cashFlow = CashFlow(
        id: _uuid.v4(),
        date: now,
        type: 'REFUND',
        amount: -cashRefundAmount, // Negative for outflow
        paymentMethod: 'cash',
        returnId: returnRecord.id,
        description: 'Return - Invoice ${invoice.invoiceNumber}',
        createdAt: now,
        updatedAt: now,
        synced: false,
      );

      await DatabaseService.cashFlow.put(cashFlow.id, cashFlow);
    }

    // Restock items
    for (final item in itemsReturned) {
      final product = DatabaseService.products.get(item.productId);
      if (product != null) {
        await DatabaseService.products.put(
          product.id,
          product.copyWith(
            stockQty: product.stockQty + item.qty,
            updatedAt: now,
          ),
        );
      }
    }
    
    // Trigger Firebase sync in background (sync happens in screen after return is processed)
    // SyncHelper.triggerSync(); // Called from screen

    return returnRecord;
  }

  // Calculate refund amount for returned items
  static double calculateRefundAmount(
    Invoice invoice,
    List<ReturnItem> itemsReturned,
  ) {
    double totalRefund = 0;

    for (final returnItem in itemsReturned) {
      // Find the original invoice item
      final invoiceItem = invoice.items.firstWhere(
        (item) => item.productId == returnItem.productId,
        orElse: () => invoice.items.first,
      );

      // Calculate refund per item (original price after discount)
      final refundPerItem = invoiceItem.totalAfterDiscount /
          invoiceItem.qty; // Average price per item

      totalRefund += refundPerItem * returnItem.qty;
    }

    return totalRefund;
  }
}

