import 'package:cloud_firestore/cloud_firestore.dart';

enum SafetyEventType {
  sosTriggered,
  routeDeviation,
  locationSharingDisabled,
  emergencyContactNotified,
  safetySessionStarted,
  safetySessionEnded,
  gpsSignalLost,
  stationaryInDangerZone,
  fakeCoverActivated,
  panicShutdown,
  preTripCheckCompleted,
  safetyCheckPrompted,
}

class SafetyEventModel {
  final String id;
  final String userId;
  final String? rideId;
  final SafetyEventType eventType;
  final DateTime timestamp;
  final Map<String, dynamic>? eventData; // Additional event-specific data
  final String? description;
  final bool requiresAttention; // Whether admin should review this

  SafetyEventModel({
    required this.id,
    required this.userId,
    this.rideId,
    required this.eventType,
    required this.timestamp,
    this.eventData,
    this.description,
    this.requiresAttention = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'ride_id': rideId,
    'event_type': eventType.name,
    'timestamp': Timestamp.fromDate(timestamp),
    'event_data': eventData,
    'description': description,
    'requires_attention': requiresAttention,
  };

  factory SafetyEventModel.fromJson(Map<String, dynamic> json) {
    return SafetyEventModel(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
      rideId: json['ride_id']?.toString() ?? json['rideId']?.toString(),
      eventType: SafetyEventType.values.firstWhere(
        (e) => e.name == (json['event_type'] ?? json['eventType']),
        orElse: () => SafetyEventType.sosTriggered,
      ),
      timestamp: _parseDate(json['timestamp']) ?? DateTime.now(),
      eventData: json['event_data'] ?? json['eventData'],
      description: json['description']?.toString(),
      requiresAttention:
          (json['requires_attention'] ?? json['requiresAttention'] ?? false) ==
          true,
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
}
