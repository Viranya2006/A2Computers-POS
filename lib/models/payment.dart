import 'package:hive/hive.dart';

part 'payment.g.dart';

@HiveType(typeId: 5)
class Payment {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String invoiceId;

  @HiveField(2)
  final DateTime date;

  @HiveField(3)
  final String method; // "cash" | "card" | "cheque" | "credit" | "installment"

  @HiveField(4)
  final double amount;

  @HiveField(5)
  final String? cardReceiptNo;

  @HiveField(6)
  final String? chequeNo;

  @HiveField(7)
  final String? remarks;

  @HiveField(8)
  final String? creditNoteId; // If method is "credit"

  @HiveField(9)
  final DateTime createdAt;

  @HiveField(10)
  final DateTime updatedAt;

  @HiveField(11)
  final bool synced;

  Payment({
    required this.id,
    required this.invoiceId,
    required this.date,
    required this.method,
    required this.amount,
    this.cardReceiptNo,
    this.chequeNo,
    this.remarks,
    this.creditNoteId,
    required this.createdAt,
    required this.updatedAt,
    this.synced = false,
  });

  Payment copyWith({
    String? id,
    String? invoiceId,
    DateTime? date,
    String? method,
    double? amount,
    String? cardReceiptNo,
    String? chequeNo,
    String? remarks,
    String? creditNoteId,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? synced,
  }) {
    return Payment(
      id: id ?? this.id,
      invoiceId: invoiceId ?? this.invoiceId,
      date: date ?? this.date,
      method: method ?? this.method,
      amount: amount ?? this.amount,
      cardReceiptNo: cardReceiptNo ?? this.cardReceiptNo,
      chequeNo: chequeNo ?? this.chequeNo,
      remarks: remarks ?? this.remarks,
      creditNoteId: creditNoteId ?? this.creditNoteId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      synced: synced ?? this.synced,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'invoiceId': invoiceId,
      'date': date.toIso8601String(),
      'method': method,
      'amount': amount,
      'cardReceiptNo': cardReceiptNo,
      'chequeNo': chequeNo,
      'remarks': remarks,
      'creditNoteId': creditNoteId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: json['id'] as String,
      invoiceId: json['invoiceId'] as String,
      date: DateTime.parse(json['date'] as String),
      method: json['method'] as String,
      amount: (json['amount'] as num).toDouble(),
      cardReceiptNo: json['cardReceiptNo'] as String?,
      chequeNo: json['chequeNo'] as String?,
      remarks: json['remarks'] as String?,
      creditNoteId: json['creditNoteId'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      synced: true,
    );
  }
}

