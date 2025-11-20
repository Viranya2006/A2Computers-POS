import 'package:hive/hive.dart';

part 'job_note.g.dart';

@HiveType(typeId: 12)
class JobNote {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final DateTime date;

  @HiveField(2)
  final String title;

  @HiveField(3)
  final String details;

  @HiveField(4)
  final String status; // "OPEN" | "IN_PROGRESS" | "DONE"

  @HiveField(5)
  final String? customerId;

  @HiveField(6)
  final DateTime createdAt;

  @HiveField(7)
  final DateTime updatedAt;

  @HiveField(8)
  final bool synced;

  JobNote({
    required this.id,
    required this.date,
    required this.title,
    required this.details,
    required this.status,
    this.customerId,
    required this.createdAt,
    required this.updatedAt,
    this.synced = false,
  });

  JobNote copyWith({
    String? id,
    DateTime? date,
    String? title,
    String? details,
    String? status,
    String? customerId,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? synced,
  }) {
    return JobNote(
      id: id ?? this.id,
      date: date ?? this.date,
      title: title ?? this.title,
      details: details ?? this.details,
      status: status ?? this.status,
      customerId: customerId ?? this.customerId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      synced: synced ?? this.synced,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'title': title,
      'details': details,
      'status': status,
      'customerId': customerId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory JobNote.fromJson(Map<String, dynamic> json) {
    return JobNote(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      title: json['title'] as String,
      details: json['details'] as String,
      status: json['status'] as String,
      customerId: json['customerId'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      synced: true,
    );
  }
}

