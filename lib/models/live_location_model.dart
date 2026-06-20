import 'package:cloud_firestore/cloud_firestore.dart';

class LiveLocationModel {
  final String rideId;
  final String driverId;
  final List<String> passengerIds;
  final GeoPoint? coordinates;
  final DateTime? timestamp;
  final bool isSharingActive;
  final bool permissionDenied;
  final String? permissionError;

  const LiveLocationModel({
    required this.rideId,
    required this.driverId,
    required this.passengerIds,
    required this.coordinates,
    required this.timestamp,
    required this.isSharingActive,
    this.permissionDenied = false,
    this.permissionError,
  });

  factory LiveLocationModel.fromJson(Map<String, dynamic> json) {
    return LiveLocationModel(
      rideId: (json['ride_id'] ?? json['rideId'] ?? '').toString(),
      driverId: (json['driver_id'] ?? json['driverId'] ?? '').toString(),
      passengerIds:
          ((json['passenger_ids'] ?? json['passengerId'] ?? []) as List)
              .map((e) => e.toString())
              .toList(),
      coordinates: json['coordinates'] is GeoPoint
          ? json['coordinates'] as GeoPoint
          : null,
      timestamp: _parseDate(json['timestamp']),
      isSharingActive:
          (json['is_sharing_active'] ?? json['isSharingActive'] ?? false) ==
          true,
      permissionDenied: (json['permission_denied'] ?? false) == true,
      permissionError: json['permission_error']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'ride_id': rideId,
    'driver_id': driverId,
    'passenger_ids': passengerIds,
    'coordinates': coordinates,
    'timestamp': timestamp != null ? Timestamp.fromDate(timestamp!) : null,
    'is_sharing_active': isSharingActive,
    'permission_denied': permissionDenied,
    if (permissionError != null) 'permission_error': permissionError,
  }..removeWhere((key, value) => value == null);

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    try {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
      if (value is int) {
        if (value > 1000000000000)
          return DateTime.fromMillisecondsSinceEpoch(value);
        if (value > 1000000000)
          return DateTime.fromMillisecondsSinceEpoch(value * 1000);
      }
    } catch (_) {}
    return null;
  }
}
