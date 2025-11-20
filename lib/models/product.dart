import 'package:hive/hive.dart';

part 'product.g.dart';

@HiveType(typeId: 0)
class Product {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final String? barcode;

  @HiveField(14)
  final List<String> barcodes; // Multiple barcodes support

  @HiveField(3)
  final String? category;

  @HiveField(4)
  final double price;

  @HiveField(5)
  final double cost;

  @HiveField(6)
  final double stockQty;

  @HiveField(7)
  final int warrantyMonths;

  @HiveField(8)
  final String? supplierId;

  @HiveField(9)
  final double? reorderLevel;

  @HiveField(10)
  final bool isActive;

  @HiveField(11)
  final DateTime createdAt;

  @HiveField(12)
  final DateTime updatedAt;

  @HiveField(13)
  final bool synced;

  Product({
    required this.id,
    required this.name,
    this.barcode,
    this.barcodes = const [],
    this.category,
    required this.price,
    required this.cost,
    required this.stockQty,
    this.warrantyMonths = 0,
    this.supplierId,
    this.reorderLevel,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.synced = false,
  });

  Product copyWith({
    String? id,
    String? name,
    String? barcode,
    List<String>? barcodes,
    String? category,
    double? price,
    double? cost,
    double? stockQty,
    int? warrantyMonths,
    String? supplierId,
    double? reorderLevel,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? synced,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      barcodes: barcodes ?? this.barcodes,
      category: category ?? this.category,
      price: price ?? this.price,
      cost: cost ?? this.cost,
      stockQty: stockQty ?? this.stockQty,
      warrantyMonths: warrantyMonths ?? this.warrantyMonths,
      supplierId: supplierId ?? this.supplierId,
      reorderLevel: reorderLevel ?? this.reorderLevel,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      synced: synced ?? this.synced,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'barcode': barcode,
      'barcodes': barcodes,
      'category': category,
      'price': price,
      'cost': cost,
      'stockQty': stockQty,
      'warrantyMonths': warrantyMonths,
      'supplierId': supplierId,
      'reorderLevel': reorderLevel,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      name: json['name'] as String,
      barcode: json['barcode'] as String?,
      barcodes: json['barcodes'] != null
          ? List<String>.from(json['barcodes'] as List)
          : const [],
      category: json['category'] as String?,
      price: (json['price'] as num).toDouble(),
      cost: (json['cost'] as num).toDouble(),
      stockQty: (json['stockQty'] as num).toDouble(),
      warrantyMonths: json['warrantyMonths'] as int? ?? 0,
      supplierId: json['supplierId'] as String?,
      reorderLevel: json['reorderLevel'] != null
          ? (json['reorderLevel'] as num).toDouble()
          : null,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      synced: true,
    );
  }
}

