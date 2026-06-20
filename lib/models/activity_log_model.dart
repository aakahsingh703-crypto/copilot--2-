import 'package:cloud_firestore/cloud_firestore.dart';

enum ActivityLogType {
  bookingRequested,
  bookingApproved,
  bookingRejected,
  bookingCancelledByPassenger,
  bookingCancelledByDriver,
  bookingCancelledBySystem,
  rideCreated,
  rideUpdated,
  rideCancelled,
}

class ActivityLogModel {
  final String id;
  final String rideId;
  final String? bookingId; // null for ride-level events
  final ActivityLogType type;
  final String actorId; // User who performed the action
  final String actorName; // Name of the user
  final String actorRole; // 'driver' or 'passenger'
  final String description; // Human-readable description
  final Map<String, dynamic>? metadata; // Additional data (seats, reason, etc.)
  final DateTime timestamp;

  ActivityLogModel({
    required this.id,
    required this.rideId,
    this.bookingId,
    required this.type,
    required this.actorId,
    required this.actorName,
    required this.actorRole,
    required this.description,
    this.metadata,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'rideId': rideId,
        'bookingId': bookingId,
        'type': type.name,
        'actorId': actorId,
        'actorName': actorName,
        'actorRole': actorRole,
        'description': description,
        'metadata': metadata,
        'timestamp': Timestamp.fromDate(timestamp),
      };

  factory ActivityLogModel.fromJson(Map<String, dynamic> json) {
    ActivityLogType type;
    try {
      type = ActivityLogType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => ActivityLogType.bookingRequested,
      );
    } catch (_) {
      type = ActivityLogType.bookingRequested;
    }

    return ActivityLogModel(
      id: json['id'] ?? '',
      rideId: json['rideId'] ?? '',
      bookingId: json['bookingId'],
      type: type,
      actorId: json['actorId'] ?? '',
      actorName: json['actorName'] ?? '',
      actorRole: json['actorRole'] ?? '',
      description: json['description'] ?? '',
      metadata: json['metadata'] != null
          ? Map<String, dynamic>.from(json['metadata'])
          : null,
      timestamp: json['timestamp'] is Timestamp
          ? (json['timestamp'] as Timestamp).toDate()
          : DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
              DateTime.now(),
    );
  }

  ActivityLogModel copyWith({
    String? id,
    String? rideId,
    String? bookingId,
    ActivityLogType? type,
    String? actorId,
    String? actorName,
    String? actorRole,
    String? description,
    Map<String, dynamic>? metadata,
    DateTime? timestamp,
  }) =>
      ActivityLogModel(
        id: id ?? this.id,
        rideId: rideId ?? this.rideId,
        bookingId: bookingId ?? this.bookingId,
        type: type ?? this.type,
        actorId: actorId ?? this.actorId,
        actorName: actorName ?? this.actorName,
        actorRole: actorRole ?? this.actorRole,
        description: description ?? this.description,
        metadata: metadata ?? this.metadata,
        timestamp: timestamp ?? this.timestamp,
      );
}

