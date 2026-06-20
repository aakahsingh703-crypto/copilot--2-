import 'package:cloud_firestore/cloud_firestore.dart';

class VehicleModel {
  final String id;
  final String userId;
  final String brand;
  final String model;
  final String color;
  final String registrationNumber;
  final String? seatingLayout; // e.g., "2+3", "2+2+3"
  final List<String> photoUrls; // Vehicle pictures
  final bool isDefault; // Default vehicle for publishing rides
  final DateTime createdAt;
  final DateTime updatedAt;

  VehicleModel({
    required this.id,
    required this.userId,
    required this.brand,
    required this.model,
    required this.color,
    required this.registrationNumber,
    this.seatingLayout,
    this.photoUrls = const [],
    this.isDefault = false,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'brand': brand,
    'model': model,
    'color': color,
    'registration_number': registrationNumber,
    'seating_layout': seatingLayout,
    'photo_urls': photoUrls,
    'is_default': isDefault,
    'created_at': Timestamp.fromDate(createdAt),
    'updated_at': Timestamp.fromDate(updatedAt),
  };

  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    return VehicleModel(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
      brand: (json['brand'] ?? '').toString(),
      model: (json['model'] ?? '').toString(),
      color: (json['color'] ?? '').toString(),
      registrationNumber:
          (json['registration_number'] ?? json['registrationNumber'] ?? '')
              .toString(),
      seatingLayout:
          json['seating_layout']?.toString() ??
          json['seatingLayout']?.toString(),
      photoUrls: (json['photo_urls'] ?? json['photoUrls'] ?? []).cast<String>(),
      isDefault: (json['is_default'] ?? json['isDefault'] ?? false) == true,
      createdAt:
          _parseDate(json['created_at'] ?? json['createdAt']) ?? DateTime.now(),
      updatedAt:
          _parseDate(json['updated_at'] ?? json['updatedAt']) ?? DateTime.now(),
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

  VehicleModel copyWith({
    String? id,
    String? userId,
    String? brand,
    String? model,
    String? color,
    String? registrationNumber,
    String? seatingLayout,
    List<String>? photoUrls,
    bool? isDefault,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return VehicleModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      color: color ?? this.color,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      seatingLayout: seatingLayout ?? this.seatingLayout,
      photoUrls: photoUrls ?? this.photoUrls,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
