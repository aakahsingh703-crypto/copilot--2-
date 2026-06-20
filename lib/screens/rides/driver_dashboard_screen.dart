import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:copilot/providers/auth_provider.dart';
import 'package:copilot/providers/ride_provider.dart';
import 'package:copilot/providers/booking_provider.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/models/booking_model.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/screens/rides/post_ride_screen.dart';
import 'package:copilot/screens/rides/edit_ride_sheet.dart';
import 'package:copilot/screens/rides/driver_active_ride_dashboard.dart';
import 'package:copilot/screens/reviews/driver_reviews_screen.dart';
import 'package:copilot/widgets/animations/staggered_list_animation.dart';
import 'package:copilot/widgets/animations/animated_card.dart';
import 'package:copilot/widgets/animations/animated_counter.dart';
import 'package:flutter/services.dart';

class DriverDashboardScreen extends ConsumerWidget {
  const DriverDashboardScreen({super.key});

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final rideDate = DateTime(date.year, date.month, date.day);

    if (rideDate == today) {
      return 'Today';
    } else if (rideDate == today.add(const Duration(days: 1))) {
      return 'Tomorrow';
    }
    return DateFormat('MMM d, yyyy').format(date);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userDataAsync = ref.watch(currentUserDataProvider);
    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (authUser) {
        if (authUser == null) {
          return const Center(child: Text('Please login'));
        }

        return userDataAsync.when(
          data: (userData) {
            if (userData == null) {
              return const Center(child: CircularProgressIndicator());
            }

            final driverRidesAsync = ref.watch(
              driverRidesProvider(userData.id),
            );
            final driverBookingsAsync = ref.watch(
              driverBookingsProvider(userData.id),
            );

            return Scaffold(
              backgroundColor: AppColors.backgroundLight,
              body: SafeArea(
                child: Column(
                  children: [
                    // Header with back button
                    Container(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.xl,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreenDark,
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(AppRadius.xl),
                          bottomRight: Radius.circular(AppRadius.xl),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Back button and title row
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: AppColors.cardWhite,
                                  size: 20,
                                ),
                                onPressed: () {
                                  Navigator.of(context).pop();
                                },
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Driver Dashboard',
                                      style: AppTypography.titleLarge.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.cardWhite,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Manage your rides and earnings',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColors.cardWhite.withOpacity(
                                          0.9,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Content
                    Expanded(
                      child: driverRidesAsync.when(
                        data: (rides) {
                          return driverBookingsAsync.when(
                            data: (bookings) {
                              // Calculate statistics
                              final now = DateTime.now();
                              final thisMonthStart = DateTime(
                                now.year,
                                now.month,
                                1,
                              );
                              final activeRides = rides.where((r) {
                                final rideDate = DateTime(
                                  r.date.year,
                                  r.date.month,
                                  r.date.day,
                                );
                                final today = DateTime(
                                  now.year,
                                  now.month,
                                  now.day,
                                );
                                return rideDate.isAfter(today) ||
                                    rideDate == today;
                              }).toList();

                              // Calculate earnings for this month
                              double thisMonthEarnings = 0;
                              for (final booking in bookings) {
                                if (booking.status == 'confirmed' ||
                                    booking.status == 'completed') {
                                  final bookingDate = booking.createdAt;
                                  if (bookingDate.isAfter(thisMonthStart)) {
                                    thisMonthEarnings += booking.totalPrice;
                                  }
                                }
                              }

                              // Calculate total rides
                              final totalRides = rides.length;

                              // Get rating from user data
                              final rating = userData.rating;

                              return SingleChildScrollView(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Summary Statistics Cards
                                    Row(
                                      children: [
                                        Expanded(
                                          child: StaggeredListAnimation(
                                            index: 0,
                                            child: _StatCard(
                                              icon: Icons.attach_money,
                                              iconColor: AppColors.primaryGreen,
                                              iconBgColor:
                                                  AppColors.backgroundPastel,
                                              label: 'This Month',
                                              value:
                                                  '₹${thisMonthEarnings.toStringAsFixed(0)}',
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.md),
                                        Expanded(
                                          child: StaggeredListAnimation(
                                            index: 1,
                                            child: _StatCard(
                                              icon: Icons.people_outline,
                                              iconColor: AppColors.info,
                                              iconBgColor: AppColors.info
                                                  .withOpacity(0.1),
                                              label: 'Total Rides',
                                              value: '$totalRides',
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: StaggeredListAnimation(
                                            index: 2,
                                            child: _StatCard(
                                              icon: Icons.star_outline,
                                              iconColor: Colors.amber,
                                              iconBgColor: Colors.amber
                                                  .withOpacity(0.1),
                                              label: 'Rating',
                                              value:
                                                  '${rating.toStringAsFixed(1)} ★',
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.md),
                                        Expanded(
                                          child: StaggeredListAnimation(
                                            index: 3,
                                            child: _StatCard(
                                              icon: Icons.trending_up,
                                              iconColor: Colors.purple,
                                              iconBgColor: Colors.purple
                                                  .withOpacity(0.1),
                                              label: 'Active Rides',
                                              value: '${activeRides.length}',
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.lg),

                                    // Post a New Ride Button
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        onPressed: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const PostRideScreen(),
                                            ),
                                          );
                                        },
                                        icon: Icon(
                                          Icons.add,
                                          color: AppColors.cardWhite,
                                        ),
                                        label: Text(
                                          'Post a New Ride',
                                          style: AppTypography.labelLarge
                                              .copyWith(
                                                color: AppColors.cardWhite,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              AppColors.primaryGreenDark,
                                          foregroundColor: AppColors.cardWhite,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: AppSpacing.md,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.md,
                                            ),
                                          ),
                                          elevation: 0,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xl),

                                    // Your Rides Section
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Your Rides',
                                          style: AppTypography.titleMedium
                                              .copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            // TODO: Navigate to all rides view
                                          },
                                          child: Text(
                                            'View All',
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.md),

                                    // Ride Cards
                                    if (activeRides.isEmpty)
                                      Center(
                                        child: Padding(
                                          padding: const EdgeInsets.all(
                                            AppSpacing.xl,
                                          ),
                                          child: Column(
                                            children: [
                                              Icon(
                                                Icons.directions_car_outlined,
                                                size: 64,
                                                color: AppColors.textTertiary,
                                              ),
                                              const SizedBox(
                                                height: AppSpacing.md,
                                              ),
                                              Text(
                                                'No active rides',
                                                style: AppTypography.bodyMedium
                                                    .copyWith(
                                                      color: AppColors
                                                          .textSecondary,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                    else
                                      ...activeRides
                                          .take(2)
                                          .toList()
                                          .asMap()
                                          .entries
                                          .map((entry) {
                                            final index = entry.key;
                                            final ride = entry.value;
                                            // Count new requests (pending bookings)
                                            final newRequests = bookings
                                                .where(
                                                  (b) =>
                                                      b.rideId == ride.id &&
                                                      b.status == 'pending',
                                                )
                                                .length;

                                            // Calculate booked seats
                                            final bookedSeats = ride
                                                .bookedPassengers
                                                .where(
                                                  (p) =>
                                                      p.bookingStatus ==
                                                      'confirmed',
                                                )
                                                .length;

                                            // Calculate earnings for this ride
                                            double rideEarnings = 0;
                                            for (final booking in bookings) {
                                              if (booking.rideId == ride.id &&
                                                  (booking.status ==
                                                          'confirmed' ||
                                                      booking.status ==
                                                          'completed')) {
                                                rideEarnings +=
                                                    booking.totalPrice;
                                              }
                                            }

                                            return StaggeredListAnimation(
                                              index: index + 4,
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: AppSpacing.md,
                                                ),
                                                child: _DriverRideCard(
                                                  ride: ride,
                                                  newRequests: newRequests,
                                                  bookedSeats: bookedSeats,
                                                  totalSeats:
                                                      ride.availableSeats +
                                                      bookedSeats,
                                                  earnings: rideEarnings,
                                                ),
                                              ),
                                            );
                                          })
                                          .toList(),

                                    const SizedBox(height: AppSpacing.lg),

                                    // Additional Cards
                                    _InfoCard(
                                      icon: Icons.account_balance_wallet,
                                      iconColor: AppColors.primaryGreen,
                                      iconBgColor: AppColors.backgroundPastel,
                                      title: 'Earnings & Wallet',
                                      subtitle: 'View your earnings',
                                      onTap: () {
                                        // TODO: Navigate to earnings screen
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Earnings feature coming soon',
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    _InfoCard(
                                      icon: Icons.star_outline,
                                      iconColor: AppColors.info,
                                      iconBgColor: AppColors.info.withOpacity(
                                        0.1,
                                      ),
                                      title: 'Reviews & Ratings',
                                      subtitle:
                                          '${rating.toStringAsFixed(1)} stars from passengers',
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => DriverReviewsScreen(
                                              driverId: userData.id,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                            loading: () => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            error: (_, __) => const Center(
                              child: Text('Error loading bookings'),
                            ),
                          );
                        },
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (_, __) =>
                            const Center(child: Text('Error loading rides')),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) =>
              const Center(child: Text('Error loading user data')),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => const Center(child: Text('Error')),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _DriverRideCard extends StatelessWidget {
  final RideModel ride;
  final int newRequests;
  final int bookedSeats;
  final int totalSeats;
  final double earnings;

  const _DriverRideCard({
    required this.ride,
    required this.newRequests,
    required this.bookedSeats,
    required this.totalSeats,
    required this.earnings,
  });

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final rideDate = DateTime(date.year, date.month, date.day);

    if (rideDate == today) {
      return 'Today';
    } else if (rideDate == today.add(const Duration(days: 1))) {
      return 'Tomorrow';
    }
    return DateFormat('MMM d, yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status and Requests badges
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Active',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.cardWhite,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (newRequests > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warning,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '$newRequests new requests',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.cardWhite,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Route
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  ride.departureCity,
                  style: AppTypography.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  ride.destinationCity,
                  style: AppTypography.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Date & Time
          Row(
            children: [
              Icon(
                Icons.calendar_today,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                '${_formatDate(ride.date)}, ${ride.time}',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Booked Seats
          Row(
            children: [
              Icon(
                Icons.people_outline,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                '$bookedSeats/$totalSeats booked',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Earnings
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Earnings',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '₹${earnings.toStringAsFixed(0)}',
                    style: AppTypography.titleMedium.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => EditRideSheet(ride: ride),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.borderLight),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                    ),
                    child: const Text('Edit'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => DriverActiveRideDashboard(ride: ride),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreenDark,
                      foregroundColor: AppColors.cardWhite,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Manage',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.cardWhite,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _InfoCard({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: AppShadows.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}
