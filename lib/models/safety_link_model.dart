import 'package:cloud_firestore/cloud_firestore.dart';

class SafetyLinkModel {
  final String id;
  final String userId; // Owner of this safety link
  final String rideId; // Active ride ID (null if not on a ride)
  final String shareToken; // Unique token for sharing
  final String? sharedWithUserId; // If shared with a specific user
  final String? sharedWithPhone; // If shared via phone number
  final String? sharedWithEmail; // If shared via email
  final bool isActive; // True when user is on an active ride
  final DateTime createdAt;
  final DateTime? expiresAt; // Optional expiration
  final DateTime? lastAccessedAt; // When was this link last viewed
  final int accessCount; // How many times has this link been accessed

  SafetyLinkModel({
    required this.id,
    required this.userId,
    required this.rideId,
    required this.shareToken,
    this.sharedWithUserId,
    this.sharedWithPhone,
    this.sharedWithEmail,
    this.isActive = false,
    required this.createdAt,
    this.expiresAt,
    this.lastAccessedAt,
    this.accessCount = 0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'ride_id': rideId,
    'share_token': shareToken,
    'shared_with_user_id': sharedWithUserId,
    'shared_with_phone': sharedWithPhone,
    'shared_with_email': sharedWithEmail,
    'is_active': isActive,
    'created_at': Timestamp.fromDate(createdAt),
    'expires_at': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
    'last_accessed_at': lastAccessedAt != null
        ? Timestamp.fromDate(lastAccessedAt!)
        : null,
    'access_count': accessCount,
  };

  factory SafetyLinkModel.fromJson(Map<String, dynamic> json) {
    return SafetyLinkModel(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
      rideId: (json['ride_id'] ?? json['rideId'] ?? '').toString(),
      shareToken: (json['share_token'] ?? json['shareToken'] ?? '').toString(),
      sharedWithUserId:
          json['shared_with_user_id']?.toString() ??
          json['sharedWithUserId']?.toString(),
      sharedWithPhone:
          json['shared_with_phone']?.toString() ??
          json['sharedWithPhone']?.toString(),
      sharedWithEmail:
          json['shared_with_email']?.toString() ??
          json['sharedWithEmail']?.toString(),
      isActive: (json['is_active'] ?? json['isActive'] ?? false) == true,
      createdAt:
          _parseDate(json['created_at'] ?? json['createdAt']) ?? DateTime.now(),
      expiresAt: _parseDate(json['expires_at'] ?? json['expiresAt']),
      lastAccessedAt: _parseDate(
        json['last_accessed_at'] ?? json['lastAccessedAt'],
      ),
      accessCount: (json['access_count'] ?? json['accessCount'] ?? 0) as int,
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

  SafetyLinkModel copyWith({
    String? id,
    String? userId,
    String? rideId,
    String? shareToken,
    String? sharedWithUserId,
    String? sharedWithPhone,
    String? sharedWithEmail,
    bool? isActive,
    DateTime? createdAt,
    DateTime? expiresAt,
    DateTime? lastAccessedAt,
    int? accessCount,
  }) {
    return SafetyLinkModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      rideId: rideId ?? this.rideId,
      shareToken: shareToken ?? this.shareToken,
      sharedWithUserId: sharedWithUserId ?? this.sharedWithUserId,
      sharedWithPhone: sharedWithPhone ?? this.sharedWithPhone,
      sharedWithEmail: sharedWithEmail ?? this.sharedWithEmail,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
      accessCount: accessCount ?? this.accessCount,
    );
  }

  // Generate shareable URL
  String get shareableUrl {
    // In production, this would be your app's deep link or web URL
    return 'https://copilot.app/safety/$shareToken';
  }
}
