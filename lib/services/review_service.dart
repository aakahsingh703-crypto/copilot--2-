import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/models/review_model.dart';
import 'package:copilot/models/booking_model.dart';
import 'package:copilot/services/auth_service.dart';
import 'package:copilot/services/notification_service.dart';

class ReviewService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService;
  final NotificationService _notificationService;

  ReviewService({
    AuthService? authService,
    NotificationService? notificationService,
  }) : _authService = authService ?? AuthService(),
       _notificationService = notificationService ?? NotificationService();

  CollectionReference<Map<String, dynamic>> get _reviewsCollection =>
      _firestore.collection('reviews');

  CollectionReference<Map<String, dynamic>> get _bookingsCollection =>
      _firestore.collection('bookings');

  /// Submit a review after trip completion
  Future<void> submitReview({
    required String bookingId,
    required String rideId,
    required String reviewedUserId,
    required String reviewedUserName,
    required bool isReviewingDriver,
    required int rating,
    String? comment,
  }) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    // Verify booking is completed
    final bookingDoc = await _bookingsCollection.doc(bookingId).get();
    if (!bookingDoc.exists) {
      throw Exception('Booking not found');
    }

    final booking = BookingModel.fromJson(bookingDoc.data()!);
    if (booking.status != 'completed') {
      throw Exception('Can only review completed trips');
    }

    // Check if review already exists
    final existingReview = await _reviewsCollection
        .where('booking_id', isEqualTo: bookingId)
        .where('reviewer_id', isEqualTo: user.uid)
        .where('is_reviewing_driver', isEqualTo: isReviewingDriver)
        .limit(1)
        .get();

    if (existingReview.docs.isNotEmpty) {
      throw Exception('Review already submitted for this trip');
    }

    // Analyze sentiment
    final sentiment = comment != null ? _analyzeSentiment(comment) : null;

    // Validate comment for abuse
    if (comment != null) {
      final abuseCheck = _checkForAbuse(comment);
      if (!abuseCheck.isSafe) {
        throw Exception(
          abuseCheck.message ?? 'Review contains inappropriate language',
        );
      }
    }

    // Get reviewer info
    final reviewer = await _authService.getCurrentUserDataOnce();
    if (reviewer == null) throw Exception('User data not found');

    // Create review
    final reviewId = _reviewsCollection.doc().id;
    final review = ReviewModel(
      id: reviewId,
      rideId: rideId,
      bookingId: bookingId,
      reviewerId: user.uid,
      reviewerName: reviewer.name,
      reviewerPhotoUrl: reviewer.photoUrl,
      reviewedUserId: reviewedUserId,
      reviewedUserName: reviewedUserName,
      isReviewingDriver: isReviewingDriver,
      rating: rating,
      comment: comment,
      sentiment: sentiment,
      createdAt: DateTime.now(),
      isVerified: reviewer.isIdVerified,
    );

    await _reviewsCollection.doc(reviewId).set(review.toJson());

    // Update user rating (weighted average)
    await _updateUserRating(reviewedUserId);

    // Check for low ratings flag
    await _checkLowRatings(reviewedUserId);

    // Notify reviewed user
    await _notificationService.notifyUsers(
      userIds: [reviewedUserId],
      title: 'New Review Received',
      body: '${reviewer.name} rated you ${rating} star${rating > 1 ? 's' : ''}',
      extra: {
        'type': 'review_received',
        'reviewId': reviewId,
        'rating': rating,
      },
    );
  }

  /// Get reviews for a user
  Future<List<ReviewModel>> getUserReviews(
    String userId, {
    ReviewSentiment? sentimentFilter,
    int limit = 50,
  }) async {
    Query<Map<String, dynamic>> query = _reviewsCollection
        .where('reviewed_user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .limit(limit);

    if (sentimentFilter != null) {
      query = query.where('sentiment', isEqualTo: sentimentFilter.name);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => ReviewModel.fromJson(doc.data()))
        .toList();
  }

  /// Calculate weighted average rating for a user
  Future<double> calculateWeightedRating(String userId) async {
    final reviews = await getUserReviews(userId);
    if (reviews.isEmpty) return 0.0;

    double weightedSum = 0.0;
    double totalWeight = 0.0;
    final now = DateTime.now();

    for (final review in reviews) {
      // Weight: more recent reviews have higher weight
      final daysSince = now.difference(review.createdAt).inDays;
      final weight = _calculateWeight(daysSince, review.isVerified);

      weightedSum += review.rating * weight;
      totalWeight += weight;
    }

    return totalWeight > 0 ? weightedSum / totalWeight : 0.0;
  }

  double _calculateWeight(int daysSince, bool isVerified) {
    // Base weight decreases with age
    double baseWeight = 1.0 / (1.0 + daysSince / 30.0); // Decay over 30 days

    // Verified reviews get 1.2x weight, unverified get 0.8x
    final verificationMultiplier = isVerified ? 1.2 : 0.8;

    return baseWeight * verificationMultiplier;
  }

  /// Update user's rating
  Future<void> _updateUserRating(String userId) async {
    final newRating = await calculateWeightedRating(userId);
    final totalRatings = await _getTotalRatingsCount(userId);

    await _firestore.collection('users').doc(userId).update({
      'rating': newRating,
      'totalRatings': totalRatings,
      'updatedAt': Timestamp.now(),
    });
  }

  Future<int> _getTotalRatingsCount(String userId) async {
    final snapshot = await _reviewsCollection
        .where('reviewed_user_id', isEqualTo: userId)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  /// Analyze sentiment of review comment
  ReviewSentiment? _analyzeSentiment(String comment) {
    // Simple keyword-based sentiment analysis
    // In production, use ML-based sentiment analysis API
    final lowerComment = comment.toLowerCase();

    final positiveWords = [
      'great',
      'excellent',
      'amazing',
      'wonderful',
      'good',
      'nice',
      'friendly',
      'punctual',
      'safe',
      'recommend',
    ];

    final negativeWords = [
      'bad',
      'terrible',
      'awful',
      'rude',
      'late',
      'unsafe',
      'disappointed',
      'worst',
      'horrible',
      'avoid',
    ];

    int positiveCount = 0;
    int negativeCount = 0;

    for (final word in positiveWords) {
      if (lowerComment.contains(word)) positiveCount++;
    }

    for (final word in negativeWords) {
      if (lowerComment.contains(word)) negativeCount++;
    }

    if (positiveCount > negativeCount) return ReviewSentiment.positive;
    if (negativeCount > positiveCount) return ReviewSentiment.negative;
    return ReviewSentiment.neutral;
  }

  /// Check for abusive/inappropriate language
  ({bool isSafe, String? message}) _checkForAbuse(String comment) {
    // Simple keyword-based abuse detection
    // In production, use ML-based content moderation API (e.g., Google Perspective API)
    final lowerComment = comment.toLowerCase();

    final abusiveWords = [
      // Add list of abusive words/phrases
      // This is a placeholder - use proper content moderation in production
    ];

    for (final word in abusiveWords) {
      if (lowerComment.contains(word)) {
        return (
          isSafe: false,
          message:
              'Review contains inappropriate language. Please revise your review.',
        );
      }
    }

    return (isSafe: true, message: null);
  }

  /// Check for repeated low ratings and flag for moderation
  Future<void> _checkLowRatings(String userId) async {
    final recentReviews = await _reviewsCollection
        .where('reviewed_user_id', isEqualTo: userId)
        .where(
          'created_at',
          isGreaterThan: Timestamp.fromDate(
            DateTime.now().subtract(const Duration(days: 30)),
          ),
        )
        .get();

    final lowRatings = recentReviews.docs.where((doc) {
      final review = ReviewModel.fromJson(doc.data());
      return review.rating <= 2;
    }).length;

    // If 3+ low ratings in last 30 days, flag for moderation
    if (lowRatings >= 3) {
      await _firestore.collection('admin_alerts').add({
        'type': 'low_ratings_flag',
        'user_id': userId,
        'low_ratings_count': lowRatings,
        'timestamp': Timestamp.now(),
        'status': 'pending',
      });
    }
  }

  /// Report a review
  Future<void> reportReview(String reviewId, String reason) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    await _reviewsCollection.doc(reviewId).update({
      'is_reported': true,
      'report_reason': reason,
    });

    // Notify admin
    await _firestore.collection('admin_alerts').add({
      'type': 'review_reported',
      'review_id': reviewId,
      'reporter_id': user.uid,
      'reason': reason,
      'timestamp': Timestamp.now(),
      'status': 'pending',
    });
  }

  /// Trigger review reminder for completed trips
  Future<void> triggerReviewReminders() async {
    // Find completed bookings without reviews
    final completedBookings = await _bookingsCollection
        .where('status', isEqualTo: 'completed')
        .where(
          'completed_at',
          isGreaterThan: Timestamp.fromDate(
            DateTime.now().subtract(const Duration(days: 7)),
          ),
        )
        .get();

    for (final bookingDoc in completedBookings.docs) {
      final booking = BookingModel.fromJson(bookingDoc.data()!);

      // Check if reviews exist
      final reviews = await _reviewsCollection
          .where('booking_id', isEqualTo: booking.id)
          .get();

      // Check if driver reviewed passenger
      final driverReviewed = reviews.docs.any((doc) {
        final review = ReviewModel.fromJson(doc.data());
        return review.reviewerId == booking.driverId &&
            !review.isReviewingDriver;
      });

      // Check if passenger reviewed driver
      final passengerReviewed = reviews.docs.any((doc) {
        final review = ReviewModel.fromJson(doc.data());
        return review.reviewerId == booking.passengerId &&
            review.isReviewingDriver;
      });

      // Send reminders
      if (!driverReviewed) {
        await _notificationService.notifyUsers(
          userIds: [booking.driverId],
          title: 'Review Your Trip',
          body: 'Please rate ${booking.passengerName} for your completed trip',
          extra: {
            'type': 'review_reminder',
            'bookingId': booking.id,
            'rideId': booking.rideId,
          },
        );
      }

      if (!passengerReviewed) {
        await _notificationService.notifyUsers(
          userIds: [booking.passengerId],
          title: 'Review Your Trip',
          body: 'Please rate the driver for your completed trip',
          extra: {
            'type': 'review_reminder',
            'bookingId': booking.id,
            'rideId': booking.rideId,
          },
        );
      }
    }
  }
}
