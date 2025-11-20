import '../models/invoice.dart';
import '../models/invoice_item.dart';
import 'database_service.dart';

class WarrantyReturnsService {
  /// Find invoice by invoiceNumber or barcode (exact match)
  static Invoice? findInvoiceByNumberOrBarcode(String input) {
    final trimmedInput = input.trim();
    if (trimmedInput.isEmpty) return null;

    // Search by invoiceNumber first (exact match)
    try {
      final invoiceByNumber = DatabaseService.invoices.values.firstWhere(
        (inv) => inv.invoiceNumber == trimmedInput,
      );
      return invoiceByNumber;
    } catch (e) {
      // If not found by invoiceNumber, try barcode (exact match)
      try {
        final invoiceByBarcode = DatabaseService.invoices.values.firstWhere(
          (inv) => inv.barcode == trimmedInput,
        );
        return invoiceByBarcode;
      } catch (e) {
        return null;
      }
    }
  }

  /// Get all items with warranty from an invoice
  static List<InvoiceItem> getWarrantyItems(Invoice invoice) {
    return invoice.items.where((item) => item.warrantyMonths > 0).toList();
  }

  /// Check if an item is still in warranty
  static bool isItemInWarranty(Invoice invoice, InvoiceItem item, DateTime now) {
    if (item.warrantyMonths <= 0) return false;

    DateTime warrantyEndDate;
    if (item.warrantyEndDate != null) {
      warrantyEndDate = item.warrantyEndDate!;
    } else {
      // Calculate from invoice date + warrantyMonths
      warrantyEndDate = DateTime(
        invoice.date.year,
        invoice.date.month + item.warrantyMonths,
        invoice.date.day,
        invoice.date.hour,
        invoice.date.minute,
        invoice.date.second,
        invoice.date.millisecond,
        invoice.date.microsecond,
      );
    }

    return now.isBefore(warrantyEndDate) || now.isAtSameMomentAs(warrantyEndDate);
  }

  /// Get warranty end date for an item (calculate if not stored)
  static DateTime? getWarrantyEndDate(Invoice invoice, InvoiceItem item) {
    if (item.warrantyMonths <= 0) return null;

    if (item.warrantyEndDate != null) {
      return item.warrantyEndDate;
    }

    // Calculate from invoice date + warrantyMonths
    return DateTime(
      invoice.date.year,
      invoice.date.month + item.warrantyMonths,
      invoice.date.day,
      invoice.date.hour,
      invoice.date.minute,
      invoice.date.second,
      invoice.date.millisecond,
      invoice.date.microsecond,
    );
  }

  /// Get all invoices that have at least one item with warranty
  static List<Invoice> getInvoicesWithWarrantyItems() {
    return DatabaseService.invoices.values
        .where((invoice) => invoice.items.any((item) => item.warrantyMonths > 0))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date)); // Sort by date descending
  }

  /// Get all invoices with at least one valid warranty item
  static List<Invoice> getInvoicesWithValidWarranty() {
    final now = DateTime.now();
    return DatabaseService.invoices.values.where((invoice) {
      return invoice.items.any((item) =>
          item.warrantyMonths > 0 &&
          isItemInWarranty(invoice, item, now));
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Count warranty items in an invoice
  static int countWarrantyItems(Invoice invoice) {
    return invoice.items.where((item) => item.warrantyMonths > 0).length;
  }

  /// Count valid warranty items in an invoice
  static int countValidWarrantyItems(Invoice invoice) {
    final now = DateTime.now();
    return invoice.items
        .where((item) =>
            item.warrantyMonths > 0 && isItemInWarranty(invoice, item, now))
        .length;
  }
}

