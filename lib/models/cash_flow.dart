import 'package:hive/hive.dart';

part 'cash_flow.g.dart';

@HiveType(typeId: 9)
class CashFlow {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final DateTime date;

  @HiveField(2)
  final String type; // "SALE" | "REFUND" | "EXPENSE" | "INSTALLMENT"

  @HiveField(3)
  final double amount; // positive for inflow, negative for outflow

  @HiveField(4)
  final String paymentMethod; // "cash" | "card" | "cheque" | "credit"

  @HiveField(5)
  final String? invoiceId;

  @HiveField(6)
  final String? returnId;

  @HiveField(7)
  final String description;

  @HiveField(8)
  final DateTime createdAt;

  @HiveField(9)
  final DateTime updatedAt;

  @HiveField(10)
  final bool synced;

  CashFlow({
    required this.id,
    required this.date,
    required this.type,
    required this.amount,
    required this.paymentMethod,
    this.invoiceId,
    this.returnId,
    required this.description,
    required this.createdAt,
    required this.updatedAt,
    this.synced = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'type': type,
      'amount': amount,
      'paymentMethod': paymentMethod,
      'invoiceId': invoiceId,
      'returnId': returnId,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory CashFlow.fromJson(Map<String, dynamic> json) {
    return CashFlow(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      type: json['type'] as String,
      amount: (json['amount'] as num).toDouble(),
      paymentMethod: json['paymentMethod'] as String,
      invoiceId: json['invoiceId'] as String?,
      returnId: json['returnId'] as String?,
      description: json['description'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      synced: true,
    );
  }
}

