import 'package:cloud_firestore/cloud_firestore.dart';

enum ReviewSentiment { positive, neutral, negative }

class ReviewModel {
  final String id;
  final String rideId;
  final String bookingId;
  final String reviewerId; // User who wrote the review
  final String reviewerName;
  final String reviewerPhotoUrl;
  final String reviewedUserId; // User being reviewed (driver or passenger)
  final String reviewedUserName;
  final bool
  isReviewingDriver; // true if reviewing driver, false if reviewing passenger
  final int rating; // 1-5 stars
  final String? comment; // Optional text review
  final ReviewSentiment? sentiment; // Auto-detected sentiment
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isVerified; // Whether reviewer is verified
  final bool isReported; // Whether this review was reported
  final String? reportReason; // Reason if reported

  ReviewModel({
    required this.id,
    required this.rideId,
    required this.bookingId,
    required this.reviewerId,
    required this.reviewerName,
    required this.reviewerPhotoUrl,
    required this.reviewedUserId,
    required this.reviewedUserName,
    required this.isReviewingDriver,
    required this.rating,
    this.comment,
    this.sentiment,
    required this.createdAt,
    this.updatedAt,
    this.isVerified = false,
    this.isReported = false,
    this.reportReason,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'ride_id': rideId,
    'booking_id': bookingId,
    'reviewer_id': reviewerId,
    'reviewer_name': reviewerName,
    'reviewer_photo_url': reviewerPhotoUrl,
    'reviewed_user_id': reviewedUserId,
    'reviewed_user_name': reviewedUserName,
    'is_reviewing_driver': isReviewingDriver,
    'rating': rating,
    'comment': comment,
    'sentiment': sentiment?.name,
    'created_at': Timestamp.fromDate(createdAt),
    'updated_at': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    'is_verified': isVerified,
    'is_reported': isReported,
    'report_reason': reportReason,
  };

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: (json['id'] ?? '').toString(),
      rideId: (json['ride_id'] ?? json['rideId'] ?? '').toString(),
      bookingId: (json['booking_id'] ?? json['bookingId'] ?? '').toString(),
      reviewerId: (json['reviewer_id'] ?? json['reviewerId'] ?? '').toString(),
      reviewerName: (json['reviewer_name'] ?? json['reviewerName'] ?? '')
          .toString(),
      reviewerPhotoUrl:
          (json['reviewer_photo_url'] ?? json['reviewerPhotoUrl'] ?? '')
              .toString(),
      reviewedUserId: (json['reviewed_user_id'] ?? json['reviewedUserId'] ?? '')
          .toString(),
      reviewedUserName:
          (json['reviewed_user_name'] ?? json['reviewedUserName'] ?? '')
              .toString(),
      isReviewingDriver:
          (json['is_reviewing_driver'] ?? json['isReviewingDriver'] ?? false) ==
          true,
      rating: (json['rating'] ?? 0) as int,
      comment: json['comment']?.toString(),
      sentiment: json['sentiment'] != null
          ? ReviewSentiment.values.firstWhere(
              (e) => e.name == json['sentiment'],
              orElse: () => ReviewSentiment.neutral,
            )
          : null,
      createdAt:
          _parseDate(json['created_at'] ?? json['createdAt']) ?? DateTime.now(),
      updatedAt: _parseDate(json['updated_at'] ?? json['updatedAt']),
      isVerified: (json['is_verified'] ?? json['isVerified'] ?? false) == true,
      isReported: (json['is_reported'] ?? json['isReported'] ?? false) == true,
      reportReason:
          json['report_reason']?.toString() ?? json['reportReason']?.toString(),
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

  ReviewModel copyWith({
    String? id,
    String? rideId,
    String? bookingId,
    String? reviewerId,
    String? reviewerName,
    String? reviewerPhotoUrl,
    String? reviewedUserId,
    String? reviewedUserName,
    bool? isReviewingDriver,
    int? rating,
    String? comment,
    ReviewSentiment? sentiment,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isVerified,
    bool? isReported,
    String? reportReason,
  }) {
    return ReviewModel(
      id: id ?? this.id,
      rideId: rideId ?? this.rideId,
      bookingId: bookingId ?? this.bookingId,
      reviewerId: reviewerId ?? this.reviewerId,
      reviewerName: reviewerName ?? this.reviewerName,
      reviewerPhotoUrl: reviewerPhotoUrl ?? this.reviewerPhotoUrl,
      reviewedUserId: reviewedUserId ?? this.reviewedUserId,
      reviewedUserName: reviewedUserName ?? this.reviewedUserName,
      isReviewingDriver: isReviewingDriver ?? this.isReviewingDriver,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      sentiment: sentiment ?? this.sentiment,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isVerified: isVerified ?? this.isVerified,
      isReported: isReported ?? this.isReported,
      reportReason: reportReason ?? this.reportReason,
    );
  }
}
