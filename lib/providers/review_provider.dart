import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/services/review_service.dart';
import 'package:copilot/models/review_model.dart';

final reviewServiceProvider = Provider<ReviewService>((ref) => ReviewService());

final userReviewsProvider = StreamProvider.family<List<ReviewModel>, String>((
  ref,
  userId,
) {
  final reviewService = ref.watch(reviewServiceProvider);
  // Create a stream that polls for updates
  return Stream.periodic(
    const Duration(seconds: 5),
    (_) => reviewService.getUserReviews(userId),
  ).asyncMap((future) => future);
});

final userReviewsFutureProvider =
    FutureProvider.family<List<ReviewModel>, String>((ref, userId) async {
      final reviewService = ref.watch(reviewServiceProvider);
      return await reviewService.getUserReviews(userId);
    });
