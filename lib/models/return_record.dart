import 'package:hive/hive.dart';
import 'return_item.dart';

part 'return_record.g.dart';

@HiveType(typeId: 8)
class ReturnRecord {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String invoiceId;

  @HiveField(2)
  final String customerId;

  @HiveField(3)
  final DateTime date;

  @HiveField(4)
  final List<ReturnItem> itemsReturned;

  @HiveField(5)
  final String refundType; // "cash" | "credit" | "mixed"

  @HiveField(6)
  final double refundAmount;

  @HiveField(7)
  final String? creditNoteId;

  @HiveField(8)
  final String? notes;

  @HiveField(9)
  final DateTime createdAt;

  @HiveField(10)
  final DateTime updatedAt;

  @HiveField(11)
  final bool synced;

  ReturnRecord({
    required this.id,
    required this.invoiceId,
    required this.customerId,
    required this.date,
    required this.itemsReturned,
    required this.refundType,
    required this.refundAmount,
    this.creditNoteId,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.synced = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'invoiceId': invoiceId,
      'customerId': customerId,
      'date': date.toIso8601String(),
      'itemsReturned': itemsReturned.map((item) => item.toJson()).toList(),
      'refundType': refundType,
      'refundAmount': refundAmount,
      'creditNoteId': creditNoteId,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory ReturnRecord.fromJson(Map<String, dynamic> json) {
    return ReturnRecord(
      id: json['id'] as String,
      invoiceId: json['invoiceId'] as String,
      customerId: json['customerId'] as String,
      date: DateTime.parse(json['date'] as String),
      itemsReturned: (json['itemsReturned'] as List)
          .map((item) => ReturnItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      refundType: json['refundType'] as String,
      refundAmount: (json['refundAmount'] as num).toDouble(),
      creditNoteId: json['creditNoteId'] as String?,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      synced: true,
    );
  }
}

