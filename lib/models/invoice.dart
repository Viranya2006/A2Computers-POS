import 'package:hive/hive.dart';
import 'invoice_item.dart';

part 'invoice.g.dart';

@HiveType(typeId: 4)
class Invoice {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String invoiceNumber;

  @HiveField(2)
  final String? customerId;

  @HiveField(3)
  final DateTime date;

  @HiveField(4)
  final List<InvoiceItem> items;

  @HiveField(5)
  final double subTotal;

  @HiveField(6)
  final double discountTotal;

  @HiveField(7)
  final double grandTotal;

  @HiveField(8)
  final double paidAmount;

  @HiveField(9)
  final double remainingBalance;

  @HiveField(10)
  final String status; // "PAID" | "PARTIAL" | "UNPAID" | "REFUNDED"

  @HiveField(11)
  final DateTime? nextDueDate;

  @HiveField(12)
  final String barcode;

  @HiveField(13)
  final DateTime createdAt;

  @HiveField(14)
  final DateTime updatedAt;

  @HiveField(15)
  final bool synced;

  Invoice({
    required this.id,
    required this.invoiceNumber,
    this.customerId,
    required this.date,
    required this.items,
    required this.subTotal,
    required this.discountTotal,
    required this.grandTotal,
    required this.paidAmount,
    required this.remainingBalance,
    required this.status,
    this.nextDueDate,
    required this.barcode,
    required this.createdAt,
    required this.updatedAt,
    this.synced = false,
  });

  Invoice copyWith({
    String? id,
    String? invoiceNumber,
    String? customerId,
    DateTime? date,
    List<InvoiceItem>? items,
    double? subTotal,
    double? discountTotal,
    double? grandTotal,
    double? paidAmount,
    double? remainingBalance,
    String? status,
    DateTime? nextDueDate,
    String? barcode,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? synced,
  }) {
    return Invoice(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      customerId: customerId ?? this.customerId,
      date: date ?? this.date,
      items: items ?? this.items,
      subTotal: subTotal ?? this.subTotal,
      discountTotal: discountTotal ?? this.discountTotal,
      grandTotal: grandTotal ?? this.grandTotal,
      paidAmount: paidAmount ?? this.paidAmount,
      remainingBalance: remainingBalance ?? this.remainingBalance,
      status: status ?? this.status,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      barcode: barcode ?? this.barcode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      synced: synced ?? this.synced,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'invoiceNumber': invoiceNumber,
      'customerId': customerId,
      'date': date.toIso8601String(),
      'items': items.map((item) => item.toJson()).toList(),
      'subTotal': subTotal,
      'discountTotal': discountTotal,
      'grandTotal': grandTotal,
      'paidAmount': paidAmount,
      'remainingBalance': remainingBalance,
      'status': status,
      'nextDueDate': nextDueDate?.toIso8601String(),
      'barcode': barcode,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Invoice.fromJson(Map<String, dynamic> json) {
    return Invoice(
      id: json['id'] as String,
      invoiceNumber: json['invoiceNumber'] as String,
      customerId: json['customerId'] as String?,
      date: DateTime.parse(json['date'] as String),
      items: (json['items'] as List)
          .map((item) => InvoiceItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      subTotal: (json['subTotal'] as num).toDouble(),
      discountTotal: (json['discountTotal'] as num).toDouble(),
      grandTotal: (json['grandTotal'] as num).toDouble(),
      paidAmount: (json['paidAmount'] as num).toDouble(),
      remainingBalance: (json['remainingBalance'] as num).toDouble(),
      status: json['status'] as String,
      nextDueDate: json['nextDueDate'] != null
          ? DateTime.parse(json['nextDueDate'] as String)
          : null,
      barcode: json['barcode'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      synced: true,
    );
  }
}

