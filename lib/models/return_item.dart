import 'package:hive/hive.dart';

part 'return_item.g.dart';

@HiveType(typeId: 7)
class ReturnItem {
  @HiveField(0)
  final String productId;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final double qty;

  @HiveField(3)
  final double refundAmountPerItem;

  ReturnItem({
    required this.productId,
    required this.name,
    required this.qty,
    required this.refundAmountPerItem,
  });

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'name': name,
      'qty': qty,
      'refundAmountPerItem': refundAmountPerItem,
    };
  }

  factory ReturnItem.fromJson(Map<String, dynamic> json) {
    return ReturnItem(
      productId: json['productId'] as String,
      name: json['name'] as String,
      qty: (json['qty'] as num).toDouble(),
      refundAmountPerItem: (json['refundAmountPerItem'] as num).toDouble(),
    );
  }
}

