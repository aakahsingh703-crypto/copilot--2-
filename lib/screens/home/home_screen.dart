import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:copilot/providers/ride_provider.dart';
import 'package:copilot/providers/auth_provider.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/widgets/design_system/app_card.dart';
import 'package:copilot/widgets/design_system/app_search_bar.dart';
import 'package:copilot/widgets/design_system/app_ride_card.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/screens/home/map_view_screen.dart';
import 'package:copilot/screens/home/search_results_screen.dart';
import 'package:copilot/screens/rides/ride_detail_screen.dart';
import 'package:copilot/providers/settings_provider.dart';
import 'package:copilot/widgets/animations/staggered_list_animation.dart';
import 'package:copilot/widgets/animations/animated_card.dart';
import 'package:flutter/services.dart';
import 'package:copilot/l10n/app_localizations.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _selectedFilter = '2+ Seats';
  bool _isListView = true;

  String _getGreeting(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hour = DateTime.now().hour;
    if (hour < 12) return l10n?.goodMorning ?? 'Good Morning';
    if (hour < 17) return l10n?.goodAfternoon ?? 'Good Afternoon';
    return l10n?.goodEvening ?? 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final userData = ref.watch(currentUserDataProvider);
    final ridesAsync = ref.watch(allRidesProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // Top Section: Greeting and Profile
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userData.when(
                            data: (user) =>
                                user?.name != null && user!.name.isNotEmpty
                                ? '${_getGreeting(context)}, ${user.name}'
                                : _getGreeting(context),
                            loading: () => _getGreeting(context),
                            error: (_, __) => _getGreeting(context),
                          ),
                          style: AppTypography.headlineMedium.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  userData.when(
                    data: (user) => CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.backgroundPastel,
                      backgroundImage:
                          user?.photoUrl != null && user!.photoUrl!.isNotEmpty
                          ? NetworkImage(user.photoUrl!)
                          : null,
                      child: user?.photoUrl == null || user!.photoUrl!.isEmpty
                          ? Text(
                              (user?.name != null && user!.name.isNotEmpty
                                  ? user.name[0].toUpperCase()
                                  : 'U'),
                              style: AppTypography.titleMedium.copyWith(
                                color: AppColors.primaryGreen,
                              ),
                            )
                          : null,
                    ),
                    loading: () => const CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.backgroundPastel,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    error: (_, __) => const CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.backgroundPastel,
                      child: Icon(Icons.person, color: AppColors.primaryGreen),
                    ),
                  ),
                ],
              ),
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: AppSearchBar(
                hintText: 'Where do you want to go?',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SearchResultsScreen(),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // Filter Chips
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                children: [
                  _FilterChip(
                    label: 'Filters',
                    icon: Icons.tune_rounded,
                    isSelected: false,
                    onTap: () {},
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _FilterChip(
                    label: 'Today',
                    icon: Icons.access_time_rounded,
                    isSelected: false,
                    onTap: () {},
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _FilterChip(
                    label: '2+ Seats',
                    icon: Icons.person_add_rounded,
                    isSelected: true,
                    onTap: () {
                      setState(() => _selectedFilter = '2+ Seats');
                    },
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _FilterChip(
                    label: 'Under ₹30',
                    icon: Icons.attach_money_rounded,
                    isSelected: false,
                    onTap: () {},
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.sm),

            // Scroll Indicator (optional)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              height: 2,
              child: Row(
                children: [
                  Icon(
                    Icons.chevron_left,
                    size: 16,
                    color: AppColors.textTertiary,
                  ),
                  Expanded(
                    child: Container(
                      height: 2,
                      decoration: BoxDecoration(
                        color: AppColors.borderLight,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: AppColors.textTertiary,
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Available Rides Section Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  Text('Available Rides', style: AppTypography.headlineMedium),
                  const Spacer(),
                  // List/Map Toggle
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ViewToggleButton(
                          label: 'List',
                          isSelected: _isListView,
                          onTap: () => setState(() => _isListView = true),
                        ),
                        _ViewToggleButton(
                          label: 'Map',
                          isSelected: !_isListView,
                          onTap: () {
                            setState(() => _isListView = false);
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const MapViewScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // Rides List
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: ridesAsync.when(
                      loading: () => const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      error: (error, stack) => Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 48,
                              color: AppColors.error,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Failed to load rides',
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      data: (rides) {
                        if (rides.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.search_off_rounded,
                                  size: 64,
                                  color: AppColors.textTertiary,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  'No rides available',
                                  style: AppTypography.titleMedium.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.only(
                            left: AppSpacing.lg,
                            right: AppSpacing.lg,
                            bottom: 100, // Space for driver mode toggle
                          ),
                          itemCount: rides.length,
                          itemBuilder: (context, index) {
                            final ride = rides[index];
                            return StaggeredListAnimation(
                              index: index,
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.md,
                                ),
                                child: _RideCard(ride: ride),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  // Driver Mode Toggle
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      border: Border(
                        top: BorderSide(color: AppColors.borderLight, width: 1),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.directions_car_rounded,
                          color: AppColors.primaryGreen,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text('Driver Mode', style: AppTypography.labelLarge),
                        const Spacer(),
                        Switch(
                          value: ref.watch(settingsProvider).driverMode,
                          onChanged: (value) {
                            ref
                                .read(settingsProvider.notifier)
                                .setDriverMode(value);
                          },
                          activeColor: AppColors.primaryGreen,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGreen : AppColors.cardWhite,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: isSelected ? AppColors.primaryGreen : AppColors.borderLight,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: isSelected ? Colors.white : AppColors.textPrimary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewToggleButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ViewToggleButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: isSelected ? Colors.white : AppColors.textPrimary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _RideCard extends ConsumerWidget {
  final RideModel ride;

  const _RideCard({required this.ride});

  String _formatTime(String time) {
    try {
      final parts = time.split(':');
      if (parts.length < 2) return time;
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final period = hour >= 12 ? 'PM' : 'AM';
      final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
    } catch (e) {
      return time;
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
    } else {
      return DateFormat('MMM d').format(date);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timeParts = ride.time.split(':');
    final rideDateTime = DateTime(
      ride.date.year,
      ride.date.month,
      ride.date.day,
      timeParts.isNotEmpty ? (int.tryParse(timeParts[0]) ?? 0) : 0,
      timeParts.length > 1 ? (int.tryParse(timeParts[1]) ?? 0) : 0,
    );

    final currentUserData = ref.watch(currentUserDataProvider);
    final isOwnRide = currentUserData.maybeWhen(
      data: (userData) => userData != null && ride.driverId == userData.id,
      orElse: () => false,
    );

    return InkWell(
      onTap: () {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => RideDetailScreen(ride: ride)));
      },
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // "This is your ride" banner
            if (isOwnRide)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: AppColors.warning, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: AppColors.warning,
                      size: 16,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'This is your ride',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            // Driver Info Row
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.backgroundPastel,
                  backgroundImage:
                      ride.driverPhoto != null && ride.driverPhoto!.isNotEmpty
                      ? NetworkImage(ride.driverPhoto!)
                      : null,
                  child: ride.driverPhoto == null || ride.driverPhoto!.isEmpty
                      ? Text(
                          ride.driverName.isNotEmpty
                              ? ride.driverName[0].toUpperCase()
                              : '?',
                          style: AppTypography.titleMedium.copyWith(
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
                      Text(ride.driverName, style: AppTypography.titleMedium),
                      const SizedBox(height: 2),
                      Text(ride.vehicleModel, style: AppTypography.bodySmall),
                    ],
                  ),
                ),
                // Rating
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: Colors.amber,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '4.9', // TODO: Get actual rating from ride model
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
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
                  decoration: const BoxDecoration(
                    color: AppColors.primaryGreen,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    ride.departureCity,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: AppColors.textTertiary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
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

            // Details Row
            Row(
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  '${_formatDate(ride.date)}, ${_formatTime(ride.time)}',
                  style: AppTypography.bodySmall,
                ),
                const SizedBox(width: AppSpacing.md),
                Icon(
                  Icons.person_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  '${ride.availableSeats} seat${ride.availableSeats != 1 ? 's' : ''}',
                  style: AppTypography.bodySmall,
                ),
                const Spacer(),
                Text(
                  '₹${ride.pricePerSeat.toStringAsFixed(0)}',
                  style: AppTypography.titleMedium.copyWith(
                    color: AppColors.primaryGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
