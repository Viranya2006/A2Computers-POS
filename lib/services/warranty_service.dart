import '../models/invoice.dart';
import '../models/invoice_item.dart';
import 'warranty_returns_service.dart';

class WarrantyService {
  // Check if warranty is valid for an item (requires invoice for date calculation)
  static bool isWarrantyValid(Invoice invoice, InvoiceItem item) {
    return WarrantyReturnsService.isItemInWarranty(invoice, item, DateTime.now());
  }

  // Get all items with valid warranty from an invoice
  static List<InvoiceItem> getValidWarrantyItems(Invoice invoice) {
    final now = DateTime.now();
    return invoice.items.where((item) =>
        item.warrantyMonths > 0 &&
        WarrantyReturnsService.isItemInWarranty(invoice, item, now)).toList();
  }

  // Check if item can be returned (warranty check)
  static bool canReturnItem(Invoice invoice, InvoiceItem item) {
    return isWarrantyValid(invoice, item);
  }
}

