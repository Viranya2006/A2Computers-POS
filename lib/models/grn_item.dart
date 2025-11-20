import 'package:hive/hive.dart';

part 'grn_item.g.dart';

@HiveType(typeId: 10)
class GrnItem {
  @HiveField(0)
  final String productId;

  @HiveField(1)
  final double qty;

  @HiveField(2)
  final double costPrice;

  GrnItem({
    required this.productId,
    required this.qty,
    required this.costPrice,
  });

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'qty': qty,
      'costPrice': costPrice,
    };
  }

  factory GrnItem.fromJson(Map<String, dynamic> json) {
    return GrnItem(
      productId: json['productId'] as String,
      qty: (json['qty'] as num).toDouble(),
      costPrice: (json['costPrice'] as num).toDouble(),
    );
  }
}

