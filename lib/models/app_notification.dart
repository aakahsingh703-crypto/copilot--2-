import 'package:cloud_firestore/cloud_firestore.dart';

class AppNotification {
  final String id;
  final String recipientId;
  final String title;
  final String body;
  final String type;
  final bool read;
  final DateTime createdAt;
  final String? senderId;
  final Map<String, dynamic>? extra;

  AppNotification({
    required this.id,
    required this.recipientId,
    required this.title,
    required this.body,
    this.type = 'general',
    this.read = false,
    required this.createdAt,
    this.senderId,
    this.extra,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: (json['id'] ?? '').toString(),
      recipientId: (json['recipientId'] ?? json['userId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      type: (json['type'] ?? 'general').toString(),
      read: (json['read'] ?? false) == true,
      createdAt: _parseTimestamp(json['createdAt']) ?? DateTime.now(),
      senderId: json['senderId']?.toString(),
      extra: json['extra'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['extra'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'recipientId': recipientId,
      'title': title,
      'body': body,
      'type': type,
      'read': read,
      'createdAt': Timestamp.fromDate(createdAt),
      if (senderId != null) 'senderId': senderId,
      if (extra != null) 'extra': extra,
    };
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

