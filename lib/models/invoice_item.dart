import 'package:hive/hive.dart';

part 'invoice_item.g.dart';

@HiveType(typeId: 3)
class InvoiceItem {
  @HiveField(0)
  final String productId;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final double qty;

  @HiveField(3)
  final double unitPrice;

  @HiveField(4)
  final double discountPerItem;

  @HiveField(5)
  final double totalAfterDiscount;

  @HiveField(6)
  final int warrantyMonths;

  @HiveField(7)
  final DateTime? warrantyEndDate;

  InvoiceItem({
    required this.productId,
    required this.name,
    required this.qty,
    required this.unitPrice,
    this.discountPerItem = 0,
    required this.totalAfterDiscount,
    required this.warrantyMonths,
    this.warrantyEndDate,
  });

  InvoiceItem copyWith({
    String? productId,
    String? name,
    double? qty,
    double? unitPrice,
    double? discountPerItem,
    double? totalAfterDiscount,
    int? warrantyMonths,
    DateTime? warrantyEndDate,
  }) {
    return InvoiceItem(
      productId: productId ?? this.productId,
      name: name ?? this.name,
      qty: qty ?? this.qty,
      unitPrice: unitPrice ?? this.unitPrice,
      discountPerItem: discountPerItem ?? this.discountPerItem,
      totalAfterDiscount: totalAfterDiscount ?? this.totalAfterDiscount,
      warrantyMonths: warrantyMonths ?? this.warrantyMonths,
      warrantyEndDate: warrantyEndDate ?? this.warrantyEndDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'name': name,
      'qty': qty,
      'unitPrice': unitPrice,
      'discountPerItem': discountPerItem,
      'totalAfterDiscount': totalAfterDiscount,
      'warrantyMonths': warrantyMonths,
      'warrantyEndDate': warrantyEndDate?.toIso8601String(),
    };
  }

  factory InvoiceItem.fromJson(Map<String, dynamic> json) {
    return InvoiceItem(
      productId: json['productId'] as String,
      name: json['name'] as String,
      qty: (json['qty'] as num).toDouble(),
      unitPrice: (json['unitPrice'] as num).toDouble(),
      discountPerItem: (json['discountPerItem'] as num?)?.toDouble() ?? 0,
      totalAfterDiscount: (json['totalAfterDiscount'] as num).toDouble(),
      warrantyMonths: json['warrantyMonths'] as int? ?? 0,
      warrantyEndDate: json['warrantyEndDate'] != null
          ? DateTime.parse(json['warrantyEndDate'] as String)
          : null,
    );
  }
}

