import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:copilot/providers/auth_provider.dart';
import 'package:copilot/providers/booking_provider.dart';
import 'package:copilot/providers/ride_provider.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/models/booking_model.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/screens/rides/live_tracking_screen.dart';
import 'package:copilot/screens/chat/chat_screen.dart';
import 'package:copilot/providers/live_location_provider.dart';
import 'package:copilot/utils/login_prompt.dart';
import 'package:copilot/screens/auth/login_screen.dart';
import 'package:copilot/screens/auth/signup_screen.dart';
import 'package:copilot/screens/rides/driver_dashboard_screen.dart';
import 'package:copilot/providers/settings_provider.dart';
import 'package:copilot/widgets/animations/staggered_list_animation.dart';
import 'package:copilot/widgets/animations/animated_card.dart';
import 'package:flutter/services.dart';

/// My Rides screen matching the design from the image
class BookingsScreen extends ConsumerStatefulWidget {
  final BookingsInitialTab initialTab;
  const BookingsScreen({
    super.key,
    this.initialTab = BookingsInitialTab.passenger,
  });

  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

enum BookingsInitialTab { passenger, driver }

class _BookingsScreenState extends ConsumerState<BookingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: 0);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final driverMode = ref.watch(settingsProvider).driverMode;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.backgroundLight,
          appBar: driverMode
              ? null
              : AppBar(
                  backgroundColor: AppColors.cardWhite,
                  elevation: 0,
                  title: Text(
                    'My Rides',
                    style: AppTypography.titleLarge.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
          body: Column(
            children: [
              // Tab Bar (only show when driver mode is off)
              if (!driverMode) ...[
                Container(
                  color: AppColors.cardWhite,
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: AppColors.primaryGreen,
                    labelColor: AppColors.textPrimary,
                    unselectedLabelColor: AppColors.textSecondary,
                    labelStyle: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    unselectedLabelStyle: AppTypography.bodyMedium,
                    tabs: const [
                      Tab(text: 'Upcoming'),
                      Tab(text: 'Past'),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.borderLight),
              ],

              // Content
              Expanded(
                child: driverMode
                    ? const DriverDashboardScreen()
                    : authState.when(
                        data: (authUser) {
                          if (authUser == null) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24.0),
                                child: Text(
                                  'Login to see your rides.',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.bodyMedium,
                                ),
                              ),
                            );
                          }

                          final userDataAsync = ref.watch(
                            currentUserDataProvider,
                          );
                          return userDataAsync.when(
                            data: (userData) {
                              if (userData == null) {
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              }

                              return TabBarView(
                                controller: _tabController,
                                children: [
                                  _RidesListTab(
                                    userId: userData.id,
                                    isUpcoming: true,
                                  ),
                                  _RidesListTab(
                                    userId: userData.id,
                                    isUpcoming: false,
                                  ),
                                ],
                              );
                            },
                            loading: () => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            error: (err, stack) => Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('Error loading user data: $err'),
                                  const SizedBox(height: 16),
                                  ElevatedButton(
                                    onPressed: () {
                                      ref.invalidate(currentUserDataProvider);
                                    },
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (err, stack) => Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Error: $err'),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: () {
                                  ref.invalidate(authStateProvider);
                                },
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),

              // Driver Mode Toggle
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: driverMode
                      ? AppColors.warning.withOpacity(0.1)
                      : AppColors.cardWhite,
                  border: Border(
                    top: BorderSide(color: AppColors.borderLight, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.directions_car,
                      color: driverMode
                          ? AppColors.warning
                          : AppColors.textSecondary,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Driver Mode',
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Switch(
                      value: driverMode,
                      onChanged: (value) {
                        ref
                            .read(settingsProvider.notifier)
                            .setDriverMode(value);
                      },
                      activeColor: AppColors.warning,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        authState.when(
          data: (user) {
            if (user == null) {
              return LoginBlockerOverlay(
                action: 'view rides',
                onLogin: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
                onSignup: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SignUpScreen()),
                  );
                },
              );
            }
            return const SizedBox.shrink();
          },
          loading: () => const SizedBox.shrink(),
          error: (_, __) => LoginBlockerOverlay(
            action: 'view rides',
            onLogin: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
            onSignup: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const SignUpScreen()));
            },
          ),
        ),
      ],
    );
  }
}

class _RidesListTab extends ConsumerWidget {
  final String userId;
  final bool isUpcoming;

  const _RidesListTab({required this.userId, required this.isUpcoming});

  DateTime _parseDepartureDateTime(BookingModel booking) {
    try {
      final timeStr = booking.time.trim();
      int hour = 0;
      int minute = 0;

      // Handle formats like "8:30 PM", "2:30 AM"
      if (timeStr.toLowerCase().contains('pm') ||
          timeStr.toLowerCase().contains('am')) {
        final parts = timeStr.split(':');
        if (parts.length >= 2) {
          hour = int.tryParse(parts[0].trim()) ?? 0;
          final minutePart = parts[1].trim().toLowerCase();
          final minuteStr = minutePart.replaceAll(RegExp(r'[^0-9]'), '');
          minute = int.tryParse(minuteStr) ?? 0;

          if (minutePart.contains('pm') && hour < 12) {
            hour += 12;
          } else if (minutePart.contains('am') && hour == 12) {
            hour = 0;
          }
        }
      } else {
        // Handle 24-hour format like "14:30"
        final parts = timeStr.split(':');
        if (parts.length >= 2) {
          hour = int.tryParse(parts[0].trim()) ?? 0;
          minute = int.tryParse(parts[1].trim().split(' ')[0]) ?? 0;
        }
      }

      return DateTime(
        booking.date.year,
        booking.date.month,
        booking.date.day,
        hour,
        minute,
      );
    } catch (e) {
      // Fallback to date only if parsing fails
      return booking.date;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(passengerBookingsProvider(userId));

    return bookingsAsync.when(
      data: (bookings) {
        final now = DateTime.now();
        final filtered = bookings.where((booking) {
          // Parse the actual departure datetime (date + time)
          final departureDateTime = _parseDepartureDateTime(booking);

          // Check if the ride has passed
          final isPast =
              departureDateTime.isBefore(now) ||
              booking.status == 'completed' ||
              booking.status == 'cancelled';

          // For upcoming: show confirmed/pending bookings that haven't passed
          // For past: show completed/cancelled or rides that have passed
          if (isUpcoming) {
            return !isPast &&
                (booking.status == 'confirmed' || booking.status == 'pending');
          } else {
            return isPast ||
                booking.status == 'completed' ||
                booking.status == 'cancelled';
          }
        }).toList();

        if (filtered.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.event_busy, size: 64, color: AppColors.textTertiary),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'No rides found',
                  style: AppTypography.titleMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final booking = filtered[index];
            return StaggeredListAnimation(
              index: index,
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _RideCard(booking: booking),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppColors.error),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Error loading rides',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RideCard extends ConsumerWidget {
  final BookingModel booking;

  const _RideCard({required this.booking});

  String _getStatusText() {
    switch (booking.status) {
      case 'confirmed':
        return 'Confirmed';
      case 'pending':
        return 'Pending';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return booking.status;
    }
  }

  Color _getStatusColor() {
    switch (booking.status) {
      case 'confirmed':
        return AppColors.success;
      case 'pending':
        return AppColors.warning;
      case 'completed':
        return AppColors.primaryGreen;
      case 'cancelled':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
    }
  }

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

  String _formatRideId() {
    // Generate a ride ID from booking ID
    final id = booking.id;
    if (id.length >= 5) {
      return '#${id.substring(0, 5)}';
    }
    return '#${id.padLeft(5, '0')}';
  }

  Future<void> _trackRide(BuildContext context, WidgetRef ref) async {
    final rideAsync = ref.read(rideStreamByIdProvider(booking.rideId));
    final ride = await rideAsync.value;
    if (ride != null && context.mounted) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => LiveTrackingScreen(ride: ride)));
    }
  }

  Future<void> _messageDriver(BuildContext context, WidgetRef ref) async {
    final authService = ref.read(authServiceProvider);
    final driver = await authService.getUserByIdOnce(booking.driverId);
    if (driver != null && context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            otherUserId: booking.driverId,
            otherUserName: driver.name,
            otherUserPhoto: driver.photoUrl,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rideAsync = ref.watch(rideStreamByIdProvider(booking.rideId));
    final statusColor = _getStatusColor();

    return AnimatedCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderRadius: AppRadius.md,
      backgroundColor: AppColors.cardWhite,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Status Badge and Ride ID
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _getStatusText(),
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.cardWhite,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                _formatRideId(),
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Driver Info and Route Information
          rideAsync.when(
            data: (ride) {
              if (ride == null) {
                return const SizedBox.shrink();
              }
              return Column(
                children: [
                  // Driver Info
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.backgroundPastel,
                        backgroundImage: ride.driverPhoto.isNotEmpty
                            ? NetworkImage(ride.driverPhoto)
                            : null,
                        child: ride.driverPhoto.isEmpty
                            ? Text(
                                ride.driverName.isNotEmpty
                                    ? ride.driverName[0].toUpperCase()
                                    : '?',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColors.primaryGreen,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ride.driverName,
                              style: AppTypography.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.calendar_today,
                                  size: 14,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${_formatDate(booking.date)}, ${booking.time}',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // Route Information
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
                          ride.departureAddress.isNotEmpty
                              ? ride.departureAddress
                              : ride.departureCity,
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
                          ride.destinationAddress.isNotEmpty
                              ? ride.destinationAddress
                              : ride.destinationCity,
                          style: AppTypography.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.md),

          // Price and Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹${booking.totalPrice.toStringAsFixed(0)}',
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  OutlinedButton(
                    onPressed: () => _trackRide(context, ref),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.borderLight),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                    ),
                    child: Text('Track', style: AppTypography.labelMedium),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ElevatedButton(
                    onPressed: () => _messageDriver(context, ref),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreenDark,
                      foregroundColor: AppColors.cardWhite,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Message',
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
