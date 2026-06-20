import 'package:cloud_firestore/cloud_firestore.dart';

class EmergencyContactModel {
  final String id;
  final String userId; // Owner of this contact
  final String name;
  final String phoneNumber;
  final String? email;
  final String? relationship; // e.g., "Family", "Friend", "Colleague"
  final bool isVerified; // Phone number verification status
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isPrimary; // Primary emergency contact

  EmergencyContactModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.phoneNumber,
    this.email,
    this.relationship,
    this.isVerified = false,
    required this.createdAt,
    required this.updatedAt,
    this.isPrimary = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'phone_number': phoneNumber,
    'email': email,
    'relationship': relationship,
    'is_verified': isVerified,
    'created_at': Timestamp.fromDate(createdAt),
    'updated_at': Timestamp.fromDate(updatedAt),
    'is_primary': isPrimary,
  };

  factory EmergencyContactModel.fromJson(Map<String, dynamic> json) {
    return EmergencyContactModel(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phoneNumber: (json['phone_number'] ?? json['phoneNumber'] ?? '')
          .toString(),
      email: json['email']?.toString(),
      relationship: json['relationship']?.toString(),
      isVerified: (json['is_verified'] ?? json['isVerified'] ?? false) == true,
      createdAt:
          _parseDate(json['created_at'] ?? json['createdAt']) ?? DateTime.now(),
      updatedAt:
          _parseDate(json['updated_at'] ?? json['updatedAt']) ?? DateTime.now(),
      isPrimary: (json['is_primary'] ?? json['isPrimary'] ?? false) == true,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    try {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String && value.isNotEmpty) {
        return DateTime.tryParse(value);
      }
    } catch (_) {}
    return null;
  }

  EmergencyContactModel copyWith({
    String? id,
    String? userId,
    String? name,
    String? phoneNumber,
    String? email,
    String? relationship,
    bool? isVerified,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isPrimary,
  }) {
    return EmergencyContactModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      relationship: relationship ?? this.relationship,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }
}
