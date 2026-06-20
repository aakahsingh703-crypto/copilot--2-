import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/providers/ride_provider.dart';
import 'package:copilot/providers/booking_provider.dart';
import 'package:copilot/services/notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/theme/app_theme.dart';

class EditRideSheet extends ConsumerStatefulWidget {
  final RideModel ride;
  const EditRideSheet({super.key, required this.ride});

  @override
  ConsumerState<EditRideSheet> createState() => _EditRideSheetState();
}

class _EditRideSheetState extends ConsumerState<EditRideSheet> {
  late DateTime _date;
  late TimeOfDay _timeOfDay;
  late int _seats;
  late String _ambience; // '', 'music', 'silent'
  late bool _petFriendly;
  late bool _hasAC;
  late bool _hasWiFi;
  late bool _hasPhoneCharging;
  late bool _hasLuggageSpace;

  @override
  void initState() {
    super.initState();
    _date = widget.ride.date;
    // Parse time like '14:30' or '2:30 PM'
    _timeOfDay =
        _parseTime(widget.ride.time) ??
        TimeOfDay(hour: widget.ride.date.hour, minute: widget.ride.date.minute);
    _seats = widget.ride.availableSeats;
    _ambience = widget.ride.ambience;
    _petFriendly = widget.ride.petFriendly;
    _hasAC = widget.ride.hasAC;
    _hasWiFi = widget.ride.hasWiFi;
    _hasPhoneCharging = widget.ride.hasPhoneCharging;
    _hasLuggageSpace = widget.ride.hasLuggageSpace;
  }

  TimeOfDay? _parseTime(String t) {
    try {
      if (t.contains(':')) {
        final parts = t.split(':');
        var hour = int.tryParse(parts[0]) ?? 0;
        var minuteStr = parts.length > 1 ? parts[1] : '0';
        // Strip AM/PM text if any
        final lower = minuteStr.toLowerCase();
        bool pm = lower.contains('pm');
        bool am = lower.contains('am');
        minuteStr = minuteStr.replaceAll(RegExp('[^0-9]'), '');
        final minute = int.tryParse(minuteStr) ?? 0;
        if (pm && hour < 12) hour += 12;
        if (am && hour == 12) hour = 0;
        return TimeOfDay(hour: hour, minute: minute);
      }
    } catch (_) {}
    return null;
  }

  DateTime _combine(DateTime d, TimeOfDay t) =>
      DateTime(d.year, d.month, d.day, t.hour, t.minute);

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(rideBookingsProvider(widget.ride.id));
    return bookingsAsync.when(
      data: (bookings) {
        final confirmedSeats = bookings
            .where((b) => b.status == 'confirmed')
            .fold<int>(0, (sum, b) => sum + b.seatsBooked);
        final minAllowed = confirmedSeats; // cannot go below confirmed seats
        final maxAllowed = widget.ride.availableSeats; // cannot increase

        // Clamp current selection into allowed range
        if (_seats < minAllowed) _seats = minAllowed;
        if (_seats > maxAllowed) _seats = maxAllowed;

        return Scaffold(
          backgroundColor: AppColors.backgroundLight,
          appBar: AppBar(
            backgroundColor: AppColors.primaryGreenDark,
            foregroundColor: Colors.white,
            title: const Text('Edit Ride'),
            elevation: 0,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Route Info
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.cardWhite,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    boxShadow: AppShadows.cardShadow,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          widget.ride.departureCity,
                          style: AppTypography.bodyMedium,
                        ),
                      ),
                      const Icon(Icons.arrow_forward, size: 16),
                      const SizedBox(width: AppSpacing.md),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          widget.ride.destinationCity,
                          style: AppTypography.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                // When? Section
                _buildWhenSection(),
                const SizedBox(height: AppSpacing.lg),
                // Available Seats Section
                _buildSeatsSection(minAllowed, maxAllowed, confirmedSeats),
                const SizedBox(height: AppSpacing.lg),
                // Ambience Section
                _buildAmbienceSection(),
                const SizedBox(height: AppSpacing.lg),
                // Pet Friendly Toggle
                _buildPetFriendlySection(),
                const SizedBox(height: AppSpacing.lg),
                // Amenities Section
                _buildAmenitiesSection(),
                const SizedBox(height: AppSpacing.xl),
                // Save Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final combined = _combine(_date, _timeOfDay);
                      if (combined.isBefore(DateTime.now())) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please choose a future date and time',
                              ),
                            ),
                          );
                        }
                        return;
                      }
                      if (_seats < minAllowed) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Seats cannot be less than $minAllowed (confirmed)',
                              ),
                            ),
                          );
                        }
                        return;
                      }
                      final rideService = ref.read(rideServiceProvider);
                      final bookingService = ref.read(bookingServiceProvider);
                      final notificationService = ref.read(
                        notificationServiceProvider,
                      );

                      // Detect if rescheduled (date/time changed)
                      final wasDateTime = widget.ride.date;
                      final isRescheduled = !combined.isAtSameMomentAs(
                        wasDateTime,
                      );

                      await rideService.updateRide(widget.ride.id, {
                        'date': Timestamp.fromDate(combined),
                        'time': _timeOfDay.format(context),
                        'availableSeats': _seats,
                        'ambience': _ambience,
                        'petFriendly': _petFriendly,
                        'hasAC': _hasAC,
                        'hasWiFi': _hasWiFi,
                        'hasPhoneCharging': _hasPhoneCharging,
                        'hasLuggageSpace': _hasLuggageSpace,
                      });

                      if (isRescheduled) {
                        // Cancel all bookings and notify passengers
                        await bookingService.cancelAllForRide(widget.ride.id);
                        try {
                          final passengerIds = bookings
                              .map((b) => b.passengerId)
                              .toSet()
                              .toList();
                          await notificationService.notifyRideRescheduled(
                            rideId: widget.ride.id,
                            passengerIds: passengerIds,
                            oldDateTime: wasDateTime,
                            newDateTime: combined,
                          );
                        } catch (_) {}
                      }
                      if (mounted) {
                        Navigator.of(context).pop(true);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Ride updated successfully'),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreenDark,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    child: const Text(
                      'Save Changes',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        );
      },
      loading: () => Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.primaryGreenDark,
          foregroundColor: Colors.white,
          title: const Text('Edit Ride'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, stack) => Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.primaryGreenDark,
          foregroundColor: Colors.white,
          title: const Text('Edit Ride'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 48, color: AppColors.error),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Error loading ride data',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: () {
                    ref.invalidate(rideBookingsProvider(widget.ride.id));
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWhenSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'When?',
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(child: _buildDateField()),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: _buildTimeField()),
          ],
        ),
      ],
    );
  }

  Widget _buildDateField() {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 365)),
          initialDate: _date.isBefore(DateTime.now()) ? DateTime.now() : _date,
        );
        if (picked != null) setState(() => _date = picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: AppColors.borderLight),
          boxShadow: AppShadows.cardShadow,
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today,
              size: 18,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                DateFormat('dd MM yyyy').format(_date),
                style: AppTypography.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeField() {
    return InkWell(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: _timeOfDay,
        );
        if (picked != null) setState(() => _timeOfDay = picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: AppColors.borderLight),
          boxShadow: AppShadows.cardShadow,
        ),
        child: Row(
          children: [
            Icon(Icons.access_time, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                _timeOfDay.format(context),
                style: AppTypography.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeatsSection(
    int minAllowed,
    int maxAllowed,
    int confirmedSeats,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Available seats (reduction only)',
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.cardWhite,
            borderRadius: BorderRadius.circular(AppRadius.md),
            boxShadow: AppShadows.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Available Seats',
                      style: AppTypography.bodyMedium,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          if (_seats > minAllowed) {
                            setState(() => _seats--);
                          }
                        },
                        icon: const Icon(Icons.remove_circle_outline),
                        color: _seats > minAllowed
                            ? AppColors.textSecondary
                            : AppColors.textTertiary,
                        iconSize: 24,
                      ),
                      Text(
                        '$_seats',
                        style: AppTypography.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          if (_seats < maxAllowed) {
                            setState(() => _seats++);
                          }
                        },
                        icon: const Icon(Icons.add_circle_outline),
                        color: _seats < maxAllowed
                            ? AppColors.primaryGreen
                            : AppColors.textTertiary,
                        iconSize: 24,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Confirmed seats: $confirmedSeats',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAmbienceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ride ambience',
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _buildAmbienceChip('No preference', '', Icons.music_off),
            _buildAmbienceChip('Music', 'music', Icons.music_note),
            _buildAmbienceChip('Silent', 'silent', Icons.volume_off),
          ],
        ),
      ],
    );
  }

  Widget _buildAmbienceChip(String label, String value, IconData icon) {
    final isSelected = _ambience == value;
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 16), const SizedBox(width: 4), Text(label)],
      ),
      selected: isSelected,
      onSelected: (_) => setState(() => _ambience = value),
      selectedColor: AppColors.primaryGreenDark,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textPrimary,
      ),
    );
  }

  Widget _buildPetFriendlySection() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Row(
        children: [
          Icon(Icons.pets, color: AppColors.primaryGreenDark),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pet friendly',
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Allow pets in the vehicle',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _petFriendly,
            onChanged: (v) => setState(() => _petFriendly = v),
            activeColor: AppColors.primaryGreenDark,
          ),
        ],
      ),
    );
  }

  Widget _buildAmenitiesSection() {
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
          Text(
            'Amenities',
            style: AppTypography.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildAmenityToggle(
            'Air Conditioning',
            _hasAC,
            (v) => setState(() => _hasAC = v),
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildAmenityToggle(
            'WiFi',
            _hasWiFi,
            (v) => setState(() => _hasWiFi = v),
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildAmenityToggle(
            'Phone Charging',
            _hasPhoneCharging,
            (v) => setState(() => _hasPhoneCharging = v),
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildAmenityToggle(
            'Luggage Space',
            _hasLuggageSpace,
            (v) => setState(() => _hasLuggageSpace = v),
          ),
        ],
      ),
    );
  }

  Widget _buildAmenityToggle(
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.bodyMedium),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: AppColors.primaryGreenDark,
        ),
      ],
    );
  }
}
