import 'package:hive/hive.dart';

part 'credit_note.g.dart';

@HiveType(typeId: 6)
class CreditNote {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String customerId;

  @HiveField(2)
  final String sourceInvoiceId;

  @HiveField(3)
  final DateTime date;

  @HiveField(4)
  final double totalCredit;

  @HiveField(5)
  final double usedAmount;

  @HiveField(6)
  final double remainingCredit;

  @HiveField(7)
  final String status; // "OPEN" | "CLOSED"

  @HiveField(8)
  final DateTime createdAt;

  @HiveField(9)
  final DateTime updatedAt;

  @HiveField(10)
  final bool synced;

  CreditNote({
    required this.id,
    required this.customerId,
    required this.sourceInvoiceId,
    required this.date,
    required this.totalCredit,
    required this.usedAmount,
    required this.remainingCredit,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.synced = false,
  });

  CreditNote copyWith({
    String? id,
    String? customerId,
    String? sourceInvoiceId,
    DateTime? date,
    double? totalCredit,
    double? usedAmount,
    double? remainingCredit,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? synced,
  }) {
    return CreditNote(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      sourceInvoiceId: sourceInvoiceId ?? this.sourceInvoiceId,
      date: date ?? this.date,
      totalCredit: totalCredit ?? this.totalCredit,
      usedAmount: usedAmount ?? this.usedAmount,
      remainingCredit: remainingCredit ?? this.remainingCredit,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      synced: synced ?? this.synced,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customerId': customerId,
      'sourceInvoiceId': sourceInvoiceId,
      'date': date.toIso8601String(),
      'totalCredit': totalCredit,
      'usedAmount': usedAmount,
      'remainingCredit': remainingCredit,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory CreditNote.fromJson(Map<String, dynamic> json) {
    return CreditNote(
      id: json['id'] as String,
      customerId: json['customerId'] as String,
      sourceInvoiceId: json['sourceInvoiceId'] as String,
      date: DateTime.parse(json['date'] as String),
      totalCredit: (json['totalCredit'] as num).toDouble(),
      usedAmount: (json['usedAmount'] as num).toDouble(),
      remainingCredit: (json['remainingCredit'] as num).toDouble(),
      status: json['status'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      synced: true,
    );
  }
}

