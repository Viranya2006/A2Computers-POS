import 'dart:typed_data';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import '../models/invoice.dart';
import '../models/customer.dart';
import '../models/return_record.dart';
import '../services/database_service.dart';

class ReceiptService {
  static Future<Uint8List> generateSalesReceiptPdf(
    Invoice invoice,
    Customer? customer,
  ) async {
    final settings = DatabaseService.settings.get('default');
    final shopName = settings?.shopName ?? 'A2 Computer Systems';
    final address = settings?.address ?? '';
    final phone = settings?.phone ?? '';
    final email = settings?.email ?? '';
    // Normalize return policy text to avoid awkward line breaks and spacing
    final rawReturnPolicyText = settings?.returnPolicyText;
    final normalizedReturnPolicyText =
        rawReturnPolicyText?.replaceAll(RegExp(r'\s+'), ' ');
    final returnPolicyText = normalizedReturnPolicyText?.trim();

    // Get all payments for this invoice
    final payments = DatabaseService.payments.values
        .where((p) => p.invoiceId == invoice.id)
        .toList();

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header with stars
              pw.Center(
                child: pw.Text(
                  '★★★★★  $shopName  ★★★★★',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              if (address.isNotEmpty)
                pw.Center(
                  child: pw.Text(
                    address,
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ),
              pw.Center(
                child: pw.Text(
                  [
                    if (phone.isNotEmpty) 'Tel: $phone',
                    if (email.isNotEmpty && phone.isNotEmpty) ' | ',
                    if (email.isNotEmpty) 'Email: $email',
                  ].join(),
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Divider(),

              // Invoice Number and Date
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'INVOICE NO: ${invoice.invoiceNumber}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    'DATE: ${DateFormat('yyyy-MM-dd  h:mm a').format(invoice.date)}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),

              // Customer Details
              if (customer != null) ...[
                pw.Text('CUSTOMER: ${customer.companyName}'),
                pw.Text('SALES PERSON: ${customer.salesPersonName}'),
                if (customer.phone != null) pw.Text('PHONE: ${customer.phone}'),
              ] else
                pw.Text('CUSTOMER: Walk-in Customer'),

              pw.SizedBox(height: 8),
              pw.Divider(),

              // Items Table Header
              pw.Row(
                children: [
                  pw.Expanded(
                    flex: 3,
                    child: pw.Text('ITEM',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  ),
                  pw.SizedBox(width: 20),
                  pw.Text('QTY',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(width: 15),
                  pw.Text('PRICE',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(width: 10),
                  pw.Text('DISC',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(width: 10),
                  pw.Text('TOTAL',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.Divider(),

              // Items List
              ...invoice.items.map((item) {
                final product = DatabaseService.products.get(item.productId);
                final itemBarcode = product?.barcode ??
                    (product?.barcodes.isNotEmpty == true
                        ? product!.barcodes.first
                        : '');
                final discountPercent = item.unitPrice > 0
                    ? ((item.discountPerItem / item.unitPrice) * 100)
                        .toStringAsFixed(0)
                    : '0';

                return pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Product name with barcode
                    pw.Text(
                      '${item.name}${itemBarcode.isNotEmpty ? ' (BARCODE: $itemBarcode)' : ''}',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                    // Warranty line (only if warranty > 0)
                    if (item.warrantyMonths > 0)
                      pw.Text(
                        '   Warranty: ${item.warrantyMonths} Months${item.warrantyEndDate != null ? ' (Ends: ${DateFormat('yyyy-MM-dd').format(item.warrantyEndDate!)})' : ''}',
                        style: const pw.TextStyle(fontSize: 8),
                      )
                    else
                      pw.Text(
                        '   Warranty: 0 Months',
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                    // Item row with quantities and prices - aligned to match header
                    pw.Row(
                      children: [
                        pw.Expanded(
                          flex: 3,
                          child: pw.SizedBox(), // Space for item name
                        ),
                        pw.SizedBox(width: 20),
                        pw.Text(
                          item.qty.toStringAsFixed(0),
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                        pw.SizedBox(width: 15),
                        pw.Text(
                          NumberFormat('#,##0.00').format(item.unitPrice),
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                        pw.SizedBox(width: 10),
                        pw.Text(
                          '$discountPercent%',
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                        pw.SizedBox(width: 10),
                        pw.Text(
                          NumberFormat('#,##0.00')
                              .format(item.totalAfterDiscount),
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 4),
                  ],
                );
              }),

              pw.Divider(),

              // Totals
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('SUB TOTAL:',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text(
                    NumberFormat('#,##0.00').format(invoice.subTotal),
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              if (invoice.discountTotal > 0)
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('DISCOUNT (Bill Level):'),
                    pw.Text(
                      NumberFormat('#,##0.00').format(invoice.discountTotal),
                    ),
                  ],
                ),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'GRAND TOTAL:',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    NumberFormat('#,##0.00').format(invoice.grandTotal),
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.Divider(),

              // Payments Section
              pw.Text(
                'PAYMENTS:',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              ...payments.map((payment) {
                String paymentText = '   ${payment.method.toUpperCase()}:';
                if (payment.method == 'card' && payment.cardReceiptNo != null) {
                  paymentText += ' (Receipt No: ${payment.cardReceiptNo})';
                } else if (payment.method == 'cheque' &&
                    payment.chequeNo != null) {
                  paymentText += ' (Cheque No: ${payment.chequeNo})';
                }
                paymentText +=
                    '  ${NumberFormat('#,##0.00').format(payment.amount)}';

                return pw.Text(
                  paymentText,
                  style: const pw.TextStyle(fontSize: 9),
                );
              }),

              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('TOTAL PAID:'),
                  pw.Text(
                    NumberFormat('#,##0.00').format(invoice.paidAmount),
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),

              if (invoice.remainingBalance > 0) ...[
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('REMAINING BALANCE:'),
                    pw.Text(
                      NumberFormat('#,##0.00').format(invoice.remainingBalance),
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
                if (invoice.nextDueDate != null)
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('NEXT PAYMENT DATE:'),
                      pw.Text(
                        DateFormat('yyyy-MM-dd').format(invoice.nextDueDate!),
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ],
                  ),
              ],

              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('INVOICE STATUS:'),
                  pw.Text(
                    invoice.status,
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),

              pw.Divider(),

              // Notes Section
              pw.Text(
                'NOTES:',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              if (invoice.remainingBalance > 0 && invoice.nextDueDate != null)
                pw.Text(
                  '- Customer will pay remaining LKR ${NumberFormat('#,##0.00').format(invoice.remainingBalance)} ${invoice.nextDueDate != null ? 'by ${DateFormat('yyyy-MM-dd').format(invoice.nextDueDate!)}' : ''}.',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              pw.Text(
                '- Invoice barcode printed at bottom for settlements.',
                style: const pw.TextStyle(fontSize: 8),
              ),

              pw.SizedBox(height: 4),
              pw.Divider(),

              // Return Policy
              if (returnPolicyText != null && returnPolicyText.isNotEmpty) ...[
                pw.Text(
                  'RETURN POLICY:',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(
                  returnPolicyText,
                  style: const pw.TextStyle(fontSize: 8),
                ),
                pw.SizedBox(height: 4),
                pw.Divider(),
              ],

              // Thank You Message
              pw.Center(
                child: pw.Text(
                  'THANK YOU FOR SHOPPING WITH US ❤️',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),

              pw.SizedBox(height: 4),
              pw.Divider(),

              // Invoice Barcode
              pw.Center(
                child: pw.Text(
                  '▌INVOICE BARCODE: ${invoice.invoiceNumber} ▌',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),

              pw.Divider(),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static Future<void> printSalesReceipt(
    Invoice invoice,
    Customer? customer,
  ) async {
    final pdfBytes = await generateSalesReceiptPdf(invoice, customer);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
    );
  }

  static Future<void> previewSalesReceipt(
    Invoice invoice,
    Customer? customer,
  ) async {
    final pdfBytes = await generateSalesReceiptPdf(invoice, customer);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: 'Receipt_${invoice.invoiceNumber}',
    );
  }

  static Future<void> printReturnReceipt(ReturnRecord returnRecord) async {
    final settings = DatabaseService.settings.get('default');
    final shopName = settings?.shopName ?? 'A2 Computer Systems';
    final invoice = DatabaseService.invoices.get(returnRecord.invoiceId);
    final customer = DatabaseService.customers.get(returnRecord.customerId);

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  shopName,
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Divider(),
              pw.Text(
                'RETURN RECEIPT',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                'Date: ${DateFormat('yyyy-MM-dd HH:mm').format(returnRecord.date)}',
              ),
              if (invoice != null) pw.Text('Invoice: ${invoice.invoiceNumber}'),
              if (customer != null)
                pw.Text('Customer: ${customer.companyName}'),
              pw.SizedBox(height: 10),
              pw.Divider(),
              pw.Text(
                'Items Returned:',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              ...returnRecord.itemsReturned.map((item) {
                return pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            '${item.name} x ${item.qty.toStringAsFixed(0)}',
                          ),
                        ),
                        pw.Text(
                          NumberFormat.currency(symbol: 'Rs. ')
                              .format(item.refundAmountPerItem * item.qty),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 3),
                  ],
                );
              }),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Refund Amount:',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    NumberFormat.currency(symbol: 'Rs. ')
                        .format(returnRecord.refundAmount),
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.Text('Refund Type: ${returnRecord.refundType.toUpperCase()}'),
              if (returnRecord.creditNoteId != null)
                pw.Text('Credit Note ID: ${returnRecord.creditNoteId}'),
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Text(
                  'Thank you!',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  /// Generates a plain text receipt for dot matrix printers (80-column format)
  static String buildInvoiceReceiptText(
    Invoice invoice,
    Customer? customer,
  ) {
    final settings = DatabaseService.settings.get('default');
    final shopName = settings?.shopName ?? 'A2 Computer Systems';
    final address = settings?.address ?? '';
    final phone = settings?.phone ?? '';
    final email = settings?.email ?? '';
    final rawReturnPolicy = settings?.returnPolicyText ??
        'Items with warranty can be returned or exchanged within valid period. Refunds can be made as cash or store credit. Store credit can be used to purchase new items (part payment allowed).';
    final returnPolicy = rawReturnPolicy.replaceAll(RegExp(r'\s+'), ' ').trim();

    // Get all payments for this invoice
    final payments = DatabaseService.payments.values
        .where((p) => p.invoiceId == invoice.id)
        .toList();

    final lines = <String>[];
    const lineWidth = 80;

    // Helper function to center text
    String centerText(String text) {
      if (text.length >= lineWidth) return text.substring(0, lineWidth);
      final padding = (lineWidth - text.length) ~/ 2;
      return ' ' * padding + text;
    }

    // Helper function to pad right
    String padRight(String text, int width) {
      if (text.length >= width) return text.substring(0, width);
      return text + (' ' * (width - text.length));
    }

    // Helper function to pad left
    String padLeft(String text, int width) {
      if (text.length >= width) return text.substring(text.length - width);
      return (' ' * (width - text.length)) + text;
    }

    // Helper function to format currency
    String formatCurrency(double amount) {
      return NumberFormat('#,##0.00').format(amount);
    }

    // Helper function to wrap text
    List<String> wrapText(String text, int width) {
      final words = text.split(' ');
      final lines = <String>[];
      String currentLine = '';
      for (final word in words) {
        if ((currentLine + word).length <= width) {
          currentLine += (currentLine.isEmpty ? '' : ' ') + word;
        } else {
          if (currentLine.isNotEmpty) {
            lines.add(padRight(currentLine, width));
            currentLine = word;
          } else {
            // Word is longer than width, truncate it
            lines.add(padRight(word.substring(0, width), width));
            currentLine = '';
          }
        }
      }
      if (currentLine.isNotEmpty) {
        lines.add(padRight(currentLine, width));
      }
      return lines;
    }

    // Header separator
    lines.add('-' * lineWidth);

    // Shop name (centered)
    lines.add(centerText(shopName.toUpperCase()));
    if (address.isNotEmpty) {
      lines.add(centerText(address));
    }
    // Phone and email on same line
    final contactLine = [
      if (phone.isNotEmpty) 'Tel: $phone',
      if (email.isNotEmpty && phone.isNotEmpty) '   Email: $email',
      if (email.isNotEmpty && phone.isEmpty) 'Email: $email',
    ].join('');
    if (contactLine.isNotEmpty) {
      lines.add(centerText(contactLine));
    }

    // Header separator
    lines.add('-' * lineWidth);

    // Invoice number and date
    final invoiceLine = 'INVOICE NO: ${invoice.invoiceNumber}';
    final dateStr = DateFormat('yyyy-MM-dd  HH:mm').format(invoice.date);
    final dateLine = 'DATE: $dateStr';
    final invoiceDateLine = padRight(invoiceLine, 40) + padLeft(dateLine, 40);
    lines.add(invoiceDateLine);

    // Customer details
    if (customer != null) {
      lines.add('CUSTOMER   : ${padRight(customer.companyName, 60)}');
      lines.add('SALES PERS.: ${padRight(customer.salesPersonName, 60)}');
      if (customer.phone != null && customer.phone!.isNotEmpty) {
        lines.add('PHONE      : ${padRight(customer.phone!, 60)}');
      }
    } else {
      lines.add('CUSTOMER   : Walk-in Customer');
    }

    // Separator
    lines.add('-' * lineWidth);

    // Items table header
    lines.add('ITEM${' ' * 30}QTY   PRICE    DISC      TOTAL');
    lines.add('-' * lineWidth);

    // Items
    for (final item in invoice.items) {
      final product = DatabaseService.products.get(item.productId);
      final barcode = product?.barcode ??
          (product?.barcodes.isNotEmpty == true
              ? product!.barcodes.first
              : '');

      // Item name with barcode
      final itemName = barcode.isNotEmpty
          ? '${item.name} (BARCODE: $barcode)'
          : item.name;
      final nameLines = wrapText(itemName, 34);
      for (final nameLine in nameLines) {
        lines.add('${padRight(nameLine, 34)}${' ' * 46}');
      }

      // Warranty line (only if warrantyMonths > 0)
      if (item.warrantyMonths > 0) {
        DateTime warrantyEndDate;
        if (item.warrantyEndDate != null) {
          warrantyEndDate = item.warrantyEndDate!;
        } else {
          // Calculate warranty end date if not set
          warrantyEndDate = invoice.date.add(Duration(days: item.warrantyMonths * 30));
        }
        final warrantyEnd = DateFormat('yyyy-MM-dd').format(warrantyEndDate);
        lines.add('  Warranty: ${item.warrantyMonths} Months (Ends: $warrantyEnd)');
      }

      // Calculate discount display
      String discountDisplay;
      if (item.unitPrice > 0) {
        final discountPercent = (item.discountPerItem / item.unitPrice) * 100;
        if (discountPercent >= 1) {
          discountDisplay = '${discountPercent.toStringAsFixed(0)}%';
        } else {
          discountDisplay = formatCurrency(item.discountPerItem);
        }
      } else {
        discountDisplay = '0%';
      }

      // Item row with qty, price, discount, total
      // Format: spaces(34) + qty(3) + space(1) + price(10) + space(1) + disc(6) + space(6) + total(12) = 73
      final qtyStr = padLeft(item.qty.toStringAsFixed(0), 3);
      final priceStr = padLeft(formatCurrency(item.unitPrice), 10);
      final discStr = padLeft(discountDisplay, 6);
      final totalStr = padLeft(formatCurrency(item.totalAfterDiscount), 12);
      lines.add('${' ' * 34}$qtyStr $priceStr $discStr      $totalStr');
    }

    // Separator
    lines.add('-' * lineWidth);

    // Subtotal
    final subtotalLine = 'SUB TOTAL:${padLeft(formatCurrency(invoice.subTotal), 60)}';
    lines.add(subtotalLine);

    // Bill level discount
    if (invoice.discountTotal > 0) {
      final discountLine = 'DISCOUNT (Bill Level):${padLeft(formatCurrency(invoice.discountTotal), 51)}';
      lines.add(discountLine);
    }

    // Separator
    lines.add('-' * lineWidth);

    // Grand total
    final grandTotalLine = 'GRAND TOTAL:${padLeft(formatCurrency(invoice.grandTotal), 59)}';
    lines.add(grandTotalLine);

    // Separator
    lines.add('-' * lineWidth);

    // Payments section
    lines.add('PAYMENTS:');
    for (final payment in payments) {
      String paymentLine = '  ';
      switch (payment.method.toLowerCase()) {
        case 'card':
          if (payment.cardReceiptNo != null && payment.cardReceiptNo!.isNotEmpty) {
            paymentLine += 'CARD (Receipt No: ${payment.cardReceiptNo}):';
          } else {
            paymentLine += 'CARD:';
          }
          break;
        case 'cheque':
          if (payment.chequeNo != null && payment.chequeNo!.isNotEmpty) {
            paymentLine += 'CHEQUE (No: ${payment.chequeNo}):';
          } else {
            paymentLine += 'CHEQUE:';
          }
          break;
        case 'credit':
          paymentLine += 'CREDIT:';
          break;
        case 'installment':
          paymentLine += 'INSTALLMENT:';
          break;
        default:
          paymentLine += '${payment.method.toUpperCase()}:';
      }
      // Calculate padding to align amount to right (80 chars total)
      final paymentLineLength = paymentLine.length;
      final amountStr = formatCurrency(payment.amount);
      final paddingNeeded = lineWidth - paymentLineLength - amountStr.length;
      if (paddingNeeded > 0) {
        lines.add('$paymentLine${' ' * paddingNeeded}$amountStr');
      } else {
        lines.add('$paymentLine $amountStr');
      }
    }

    // Total paid
    lines.add('');
    final totalPaidLine = 'TOTAL PAID:${padLeft(formatCurrency(invoice.paidAmount), 60)}';
    lines.add(totalPaidLine);

    // Remaining balance
    final remainingLine = 'REMAINING BALANCE:${padLeft(formatCurrency(invoice.remainingBalance), 53)}';
    lines.add(remainingLine);

    // Next payment date (only if remaining balance > 0)
    if (invoice.remainingBalance > 0 && invoice.nextDueDate != null) {
      final nextDateStr = DateFormat('yyyy-MM-dd').format(invoice.nextDueDate!);
      final nextDateLine = 'NEXT PAYMENT DATE:${padLeft(nextDateStr, 52)}';
      lines.add(nextDateLine);
    }

    // Invoice status
    final statusLine = 'INVOICE STATUS:${padLeft(invoice.status, 56)}';
    lines.add(statusLine);

    // Separator
    lines.add('-' * lineWidth);

    // Notes section
    lines.add('NOTES:');
    if (invoice.remainingBalance > 0) {
      final noteText = invoice.nextDueDate != null
          ? '- Customer will pay remaining LKR ${formatCurrency(invoice.remainingBalance)} by ${DateFormat('yyyy-MM-dd').format(invoice.nextDueDate!)}.'
          : '- Customer will pay remaining LKR ${formatCurrency(invoice.remainingBalance)} next month.';
      final noteLines = wrapText(noteText, lineWidth);
      for (final noteLine in noteLines) {
        lines.add(noteLine);
      }
    }
    lines.add('- Invoice number is printed below for settlements.');

    // Separator
    lines.add('-' * lineWidth);

    // Return policy
    lines.add('RETURN POLICY:');
    final policyLines = wrapText(returnPolicy, lineWidth);
    for (final policyLine in policyLines) {
      lines.add(policyLine);
    }

    // Separator
    lines.add('-' * lineWidth);

    // Thank you message
    lines.add(centerText('THANK YOU FOR SHOPPING WITH US'));

    // Separator
    lines.add('-' * lineWidth);

    // Invoice barcode at bottom
    lines.add('INVOICE NO (SCAN/REF): ${invoice.invoiceNumber}');

    // Separator
    lines.add('-' * lineWidth);

    return lines.join('\n');
  }

  /// Generates a plain text return receipt for dot matrix printers (80-column format)
  static String buildReturnReceiptText(
    ReturnRecord returnRecord,
    Invoice invoice,
    Customer? customer, {
    double? cashAmount,
    double? creditAmount,
  }) {
    final settings = DatabaseService.settings.get('default');
    final shopName = settings?.shopName ?? 'A2 Computer Systems';
    final address = settings?.address ?? '';
    final phone = settings?.phone ?? '';
    final email = settings?.email ?? '';

    final lines = <String>[];
    const lineWidth = 80;

    // Helper function to center text
    String centerText(String text) {
      if (text.length >= lineWidth) return text.substring(0, lineWidth);
      final padding = (lineWidth - text.length) ~/ 2;
      return ' ' * padding + text;
    }

    // Helper function to pad right
    String padRight(String text, int width) {
      if (text.length >= width) return text.substring(0, width);
      return text + (' ' * (width - text.length));
    }

    // Helper function to pad left
    String padLeft(String text, int width) {
      if (text.length >= width) return text.substring(text.length - width);
      return (' ' * (width - text.length)) + text;
    }

    // Helper function to format currency
    String formatCurrency(double amount) {
      return NumberFormat('#,##0.00').format(amount);
    }

    // Header separator
    lines.add('-' * lineWidth);

    // Shop name (centered)
    lines.add(centerText(shopName.toUpperCase()));
    if (address.isNotEmpty) {
      lines.add(centerText(address));
    }
    // Phone and email on same line
    final contactLine = [
      if (phone.isNotEmpty) 'Tel: $phone',
      if (email.isNotEmpty && phone.isNotEmpty) '   Email: $email',
      if (email.isNotEmpty && phone.isEmpty) 'Email: $email',
    ].join('');
    if (contactLine.isNotEmpty) {
      lines.add(centerText(contactLine));
    }

    // Header separator
    lines.add('-' * lineWidth);

    // Return receipt title
    lines.add(centerText('RETURN RECEIPT'));
    lines.add('');

    // Return date and invoice number
    final returnDateStr = DateFormat('yyyy-MM-dd  HH:mm').format(returnRecord.date);
    lines.add('RETURN DATE: $returnDateStr');
    lines.add('INVOICE NO : ${invoice.invoiceNumber}');

    // Customer details
    if (customer != null) {
      lines.add('CUSTOMER   : ${padRight(customer.companyName, 60)}');
      if (customer.salesPersonName.isNotEmpty) {
        lines.add('SALES PERS.: ${padRight(customer.salesPersonName, 60)}');
      }
      if (customer.phone != null && customer.phone!.isNotEmpty) {
        lines.add('PHONE      : ${padRight(customer.phone!, 60)}');
      }
    } else {
      lines.add('CUSTOMER   : Walk-in Customer');
    }

    // Separator
    lines.add('-' * lineWidth);

    // Items returned header
    lines.add('ITEMS RETURNED:');
    lines.add('ITEM${' ' * 40}QTY      REFUND AMOUNT');
    lines.add('-' * lineWidth);

    // Items returned
    for (final item in returnRecord.itemsReturned) {
      final itemName = padRight(item.name, 44);
      final qtyStr = padLeft(item.qty.toStringAsFixed(0), 3);
      final refundAmount = item.refundAmountPerItem * item.qty;
      final refundStr = padLeft(formatCurrency(refundAmount), 15);
      lines.add('$itemName$qtyStr      $refundStr');
    }

    // Separator
    lines.add('-' * lineWidth);

    // Refund summary
    lines.add('REFUND SUMMARY:');
    lines.add('TOTAL REFUND AMOUNT:${padLeft(formatCurrency(returnRecord.refundAmount), 54)}');
    lines.add('REFUND TYPE: ${returnRecord.refundType.toUpperCase()}');

    // Show breakdown for mixed refunds
    if (returnRecord.refundType == 'mixed') {
      double actualCashAmount;
      double actualCreditAmount;
      
      if (cashAmount != null && creditAmount != null) {
        actualCashAmount = cashAmount;
        actualCreditAmount = creditAmount;
      } else if (returnRecord.creditNoteId != null) {
        // Try to get from credit note if available
        final creditNote = DatabaseService.creditNotes.get(returnRecord.creditNoteId!);
        actualCreditAmount = creditNote?.totalCredit ?? 0;
        actualCashAmount = returnRecord.refundAmount - actualCreditAmount;
      } else {
        // Fallback: split equally
        actualCashAmount = returnRecord.refundAmount / 2;
        actualCreditAmount = returnRecord.refundAmount / 2;
      }
      
      lines.add('  Cash:${padLeft(formatCurrency(actualCashAmount), 66)}');
      lines.add('  Credit:${padLeft(formatCurrency(actualCreditAmount), 64)}');
    }

    // Credit note ID if applicable
    if (returnRecord.creditNoteId != null) {
      lines.add('CREDIT NOTE ID: ${returnRecord.creditNoteId}');
    }

    // Notes if any
    if (returnRecord.notes != null && returnRecord.notes!.isNotEmpty) {
      lines.add('');
      lines.add('NOTES:');
      lines.add(returnRecord.notes!);
    }

    // Separator
    lines.add('-' * lineWidth);

    // Thank you message
    lines.add(centerText('THANK YOU'));

    // Separator
    lines.add('-' * lineWidth);

    // Return ID at bottom
    lines.add('RETURN ID: ${returnRecord.id}');

    // Separator
    lines.add('-' * lineWidth);

    return lines.join('\n');
  }
}
