import 'package:cloud_firestore/cloud_firestore.dart';

class SafetySessionModel {
  final String id;
  final String userId;
  final String rideId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final bool isActive;
  final bool isSilent; // Silent/discreet mode
  final bool isFakeCoverActive; // Fake cover screen active
  final Map<String, dynamic>? locationData; // Current GPS location
  final List<String> notifiedContactIds; // Contacts that were notified
  final int notificationCount; // How many notifications sent
  final String? triggerReason; // Why SOS was triggered
  final Map<String, dynamic>? tripInfo; // Trip details at time of trigger

  SafetySessionModel({
    required this.id,
    required this.userId,
    required this.rideId,
    required this.startedAt,
    this.endedAt,
    this.isActive = true,
    this.isSilent = false,
    this.isFakeCoverActive = false,
    this.locationData,
    this.notifiedContactIds = const [],
    this.notificationCount = 0,
    this.triggerReason,
    this.tripInfo,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'ride_id': rideId,
    'started_at': Timestamp.fromDate(startedAt),
    'ended_at': endedAt != null ? Timestamp.fromDate(endedAt!) : null,
    'is_active': isActive,
    'is_silent': isSilent,
    'is_fake_cover_active': isFakeCoverActive,
    'location_data': locationData,
    'notified_contact_ids': notifiedContactIds,
    'notification_count': notificationCount,
    'trigger_reason': triggerReason,
    'trip_info': tripInfo,
  };

  factory SafetySessionModel.fromJson(Map<String, dynamic> json) {
    return SafetySessionModel(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
      rideId: (json['ride_id'] ?? json['rideId'] ?? '').toString(),
      startedAt:
          _parseDate(json['started_at'] ?? json['startedAt']) ?? DateTime.now(),
      endedAt: _parseDate(json['ended_at'] ?? json['endedAt']),
      isActive: (json['is_active'] ?? json['isActive'] ?? true) == true,
      isSilent: (json['is_silent'] ?? json['isSilent'] ?? false) == true,
      isFakeCoverActive:
          (json['is_fake_cover_active'] ??
              json['isFakeCoverActive'] ??
              false) ==
          true,
      locationData: json['location_data'] ?? json['locationData'],
      notifiedContactIds:
          (json['notified_contact_ids'] ?? json['notifiedContactIds'] ?? [])
              .cast<String>(),
      notificationCount:
          (json['notification_count'] ?? json['notificationCount'] ?? 0) as int,
      triggerReason:
          json['trigger_reason']?.toString() ??
          json['triggerReason']?.toString(),
      tripInfo: json['trip_info'] ?? json['tripInfo'],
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

  SafetySessionModel copyWith({
    String? id,
    String? userId,
    String? rideId,
    DateTime? startedAt,
    DateTime? endedAt,
    bool? isActive,
    bool? isSilent,
    bool? isFakeCoverActive,
    Map<String, dynamic>? locationData,
    List<String>? notifiedContactIds,
    int? notificationCount,
    String? triggerReason,
    Map<String, dynamic>? tripInfo,
  }) {
    return SafetySessionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      rideId: rideId ?? this.rideId,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      isActive: isActive ?? this.isActive,
      isSilent: isSilent ?? this.isSilent,
      isFakeCoverActive: isFakeCoverActive ?? this.isFakeCoverActive,
      locationData: locationData ?? this.locationData,
      notifiedContactIds: notifiedContactIds ?? this.notifiedContactIds,
      notificationCount: notificationCount ?? this.notificationCount,
      triggerReason: triggerReason ?? this.triggerReason,
      tripInfo: tripInfo ?? this.tripInfo,
    );
  }
}
