import 'package:hive/hive.dart';

part 'settings.g.dart';

@HiveType(typeId: 13)
class Settings {
  @HiveField(0)
  final String shopName;

  @HiveField(1)
  final String? address;

  @HiveField(2)
  final String? phone;

  @HiveField(3)
  final String? email;

  @HiveField(4)
  final String? returnPolicyText;

  @HiveField(5)
  final double? taxPercentage;

  @HiveField(6)
  final DateTime updatedAt;

  @HiveField(7)
  final bool enableAutoSync;

  @HiveField(8)
  final int syncIntervalMinutes;

  Settings({
    required this.shopName,
    this.address,
    this.phone,
    this.email,
    this.returnPolicyText,
    this.taxPercentage,
    required this.updatedAt,
    this.enableAutoSync = false,
    this.syncIntervalMinutes = 5,
  });

  Settings copyWith({
    String? shopName,
    String? address,
    String? phone,
    String? email,
    String? returnPolicyText,
    double? taxPercentage,
    DateTime? updatedAt,
    bool? enableAutoSync,
    int? syncIntervalMinutes,
  }) {
    return Settings(
      shopName: shopName ?? this.shopName,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      returnPolicyText: returnPolicyText ?? this.returnPolicyText,
      taxPercentage: taxPercentage ?? this.taxPercentage,
      updatedAt: updatedAt ?? this.updatedAt,
      enableAutoSync: enableAutoSync ?? this.enableAutoSync,
      syncIntervalMinutes: syncIntervalMinutes ?? this.syncIntervalMinutes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'shopName': shopName,
      'address': address,
      'phone': phone,
      'email': email,
      'returnPolicyText': returnPolicyText,
      'taxPercentage': taxPercentage,
      'updatedAt': updatedAt.toIso8601String(),
      'enableAutoSync': enableAutoSync,
      'syncIntervalMinutes': syncIntervalMinutes,
    };
  }

  factory Settings.fromJson(Map<String, dynamic> json) {
    return Settings(
      shopName: json['shopName'] as String,
      address: json['address'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      returnPolicyText: json['returnPolicyText'] as String?,
      taxPercentage: json['taxPercentage'] != null
          ? (json['taxPercentage'] as num).toDouble()
          : null,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      enableAutoSync: json['enableAutoSync'] as bool? ?? false,
      syncIntervalMinutes: json['syncIntervalMinutes'] as int? ?? 5,
    );
  }
}

