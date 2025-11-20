import 'package:hive/hive.dart';
import 'grn_item.dart';

part 'grn.g.dart';

@HiveType(typeId: 11)
class Grn {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String supplierId;

  @HiveField(2)
  final DateTime date;

  @HiveField(3)
  final List<GrnItem> items;

  @HiveField(4)
  final String? notes;

  @HiveField(5)
  final DateTime createdAt;

  @HiveField(6)
  final DateTime updatedAt;

  @HiveField(7)
  final bool synced;

  Grn({
    required this.id,
    required this.supplierId,
    required this.date,
    required this.items,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.synced = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'supplierId': supplierId,
      'date': date.toIso8601String(),
      'items': items.map((item) => item.toJson()).toList(),
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Grn.fromJson(Map<String, dynamic> json) {
    return Grn(
      id: json['id'] as String,
      supplierId: json['supplierId'] as String,
      date: DateTime.parse(json['date'] as String),
      items: (json['items'] as List)
          .map((item) => GrnItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      synced: true,
    );
  }
}

