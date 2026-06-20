import 'package:cloud_firestore/cloud_firestore.dart';

enum ReportReason {
  safetyConcern,
  rudeBehavior,
  fraudulentActivity,
  inappropriateConduct,
  harassment,
  other,
}

enum ReportStatus { pending, underReview, resolved, dismissed }

class UserReportModel {
  final String id;
  final String reporterId; // User who reported
  final String reportedUserId; // User being reported
  final String? rideId; // Related ride if applicable
  final String? bookingId; // Related booking if applicable
  final ReportReason reason;
  final String description;
  final ReportStatus status;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final String? reviewedBy; // Admin user ID
  final String? adminNotes;
  final List<String>? evidenceUrls; // Screenshots, photos, etc.

  UserReportModel({
    required this.id,
    required this.reporterId,
    required this.reportedUserId,
    this.rideId,
    this.bookingId,
    required this.reason,
    required this.description,
    this.status = ReportStatus.pending,
    required this.createdAt,
    this.reviewedAt,
    this.reviewedBy,
    this.adminNotes,
    this.evidenceUrls,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'reporter_id': reporterId,
    'reported_user_id': reportedUserId,
    'ride_id': rideId,
    'booking_id': bookingId,
    'reason': reason.name,
    'description': description,
    'status': status.name,
    'created_at': Timestamp.fromDate(createdAt),
    'reviewed_at': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
    'reviewed_by': reviewedBy,
    'admin_notes': adminNotes,
    'evidence_urls': evidenceUrls,
  };

  factory UserReportModel.fromJson(Map<String, dynamic> json) {
    return UserReportModel(
      id: (json['id'] ?? '').toString(),
      reporterId: (json['reporter_id'] ?? json['reporterId'] ?? '').toString(),
      reportedUserId: (json['reported_user_id'] ?? json['reportedUserId'] ?? '')
          .toString(),
      rideId: json['ride_id']?.toString() ?? json['rideId']?.toString(),
      bookingId:
          json['booking_id']?.toString() ?? json['bookingId']?.toString(),
      reason: ReportReason.values.firstWhere(
        (e) => e.name == (json['reason'] ?? ''),
        orElse: () => ReportReason.other,
      ),
      description: (json['description'] ?? '').toString(),
      status: ReportStatus.values.firstWhere(
        (e) => e.name == (json['status'] ?? ''),
        orElse: () => ReportStatus.pending,
      ),
      createdAt:
          _parseDate(json['created_at'] ?? json['createdAt']) ?? DateTime.now(),
      reviewedAt: _parseDate(json['reviewed_at'] ?? json['reviewedAt']),
      reviewedBy:
          json['reviewed_by']?.toString() ?? json['reviewedBy']?.toString(),
      adminNotes:
          json['admin_notes']?.toString() ?? json['adminNotes']?.toString(),
      evidenceUrls: (json['evidence_urls'] ?? json['evidenceUrls'] ?? [])
          .cast<String>(),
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
