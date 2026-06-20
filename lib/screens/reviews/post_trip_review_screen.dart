import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/models/booking_model.dart';
import 'package:copilot/services/review_service.dart';
import 'package:copilot/services/auth_service.dart';
import 'package:copilot/services/user_report_service.dart';

final reviewServiceProvider = Provider<ReviewService>((ref) => ReviewService());

class PostTripReviewScreen extends ConsumerStatefulWidget {
  final BookingModel booking;
  final bool
  isReviewingDriver; // true if passenger reviewing driver, false if driver reviewing passenger

  const PostTripReviewScreen({
    super.key,
    required this.booking,
    required this.isReviewingDriver,
  });

  @override
  ConsumerState<PostTripReviewScreen> createState() =>
      _PostTripReviewScreenState();
}

class _PostTripReviewScreenState extends ConsumerState<PostTripReviewScreen> {
  int _selectedRating = 0;
  final TextEditingController _commentController = TextEditingController();
  bool _isSubmitting = false;
  String? _abuseWarning;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<String> _getReviewedUserName() async {
    final authService = ref.read(authServiceProvider);
    final reviewedUserId = widget.isReviewingDriver
        ? widget.booking.driverId
        : widget.booking.passengerId;

    if (widget.isReviewingDriver) {
      // For driver, we need to fetch from user data
      final user = await authService.getUserByIdOnce(reviewedUserId);
      return user?.name ?? 'Driver';
    } else {
      // For passenger, we already have the name
      return widget.booking.passengerName;
    }
  }

  Future<void> _submitReview() async {
    if (_selectedRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a rating'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Check for abuse in comment
    if (_commentController.text.isNotEmpty) {
      final reviewService = ref.read(reviewServiceProvider);
      // The service will check for abuse, but we can do a quick check here too
      final lowerComment = _commentController.text.toLowerCase();
      final abusiveWords = ['bad word', 'inappropriate']; // Placeholder
      for (final word in abusiveWords) {
        if (lowerComment.contains(word)) {
          setState(() {
            _abuseWarning =
                'Your review contains inappropriate language. Please revise before submitting.';
          });
          return;
        }
      }
    }

    setState(() => _isSubmitting = true);

    try {
      final reviewService = ref.read(reviewServiceProvider);
      final authService = ref.read(authServiceProvider);
      final reviewedUser = widget.isReviewingDriver
          ? await authService.getUserByIdOnce(widget.booking.driverId)
          : await authService.getUserByIdOnce(widget.booking.passengerId);

      if (reviewedUser == null) {
        throw Exception('User not found');
      }

      await reviewService.submitReview(
        bookingId: widget.booking.id,
        rideId: widget.booking.rideId,
        reviewedUserId: reviewedUser.id,
        reviewedUserName: reviewedUser.name,
        isReviewingDriver: widget.isReviewingDriver,
        rating: _selectedRating,
        comment: _commentController.text.trim().isEmpty
            ? null
            : _commentController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Review submitted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting review: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isReviewingDriver ? 'Rate Driver' : 'Rate Passenger',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FutureBuilder<String>(
              future: _getReviewedUserName(),
              builder: (context, snapshot) {
                final name = snapshot.data ?? 'User';
                return Text(
                  'How was your trip with $name?',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                );
              },
            ),
            const SizedBox(height: 32),

            // Star Rating
            Text(
              'Rating',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedRating = index + 1;
                      _abuseWarning = null;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(
                      index < _selectedRating ? Icons.star : Icons.star_border,
                      size: 48,
                      color: index < _selectedRating
                          ? Colors.amber
                          : Colors.grey,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 32),

            // Comment Box
            Text(
              'Write a Review (Optional)',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _commentController,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: 'Share your experience...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                errorText: _abuseWarning,
              ),
              onChanged: (value) {
                if (_abuseWarning != null) {
                  setState(() => _abuseWarning = null);
                }
              },
            ),
            if (_abuseWarning != null) ...[
              const SizedBox(height: 8),
              Text(
                _abuseWarning!,
                style: TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
            const SizedBox(height: 32),

            // Submit Button
            ElevatedButton(
              onPressed: _isSubmitting ? null : _submitReview,
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isSubmitting
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Submit Review'),
            ),
            const SizedBox(height: 16),

            // Report User Button
            OutlinedButton.icon(
              onPressed: () => _showReportDialog(context),
              icon: const Icon(Icons.flag),
              label: const Text('Report User'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showReportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report User'),
        content: const Text(
          'If you experienced safety concerns, rude behavior, or inappropriate conduct, please report it. Our team will review your report.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ReportUserScreen(
                    reportedUserId: widget.isReviewingDriver
                        ? widget.booking.driverId
                        : widget.booking.passengerId,
                    rideId: widget.booking.rideId,
                    bookingId: widget.booking.id,
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Report'),
          ),
        ],
      ),
    );
  }
}

// Placeholder for ReportUserScreen - will create separately
class ReportUserScreen extends StatelessWidget {
  final String reportedUserId;
  final String rideId;
  final String bookingId;

  const ReportUserScreen({
    super.key,
    required this.reportedUserId,
    required this.rideId,
    required this.bookingId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report User')),
      body: const Center(child: Text('Report User Screen')),
    );
  }
}

// Placeholder authServiceProvider
final authServiceProvider = Provider<AuthService>((ref) => AuthService());
