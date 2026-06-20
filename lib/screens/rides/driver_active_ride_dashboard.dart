import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/providers/live_location_provider.dart';
import 'package:copilot/providers/booking_provider.dart';
import 'package:copilot/providers/ride_provider.dart';
import 'package:copilot/widgets/activity_log_widget.dart';
import 'package:copilot/widgets/location_sharing_prompt_dialog.dart';
import 'package:copilot/screens/rides/live_tracking_screen.dart';
import 'package:copilot/screens/rides/edit_ride_sheet.dart';
import 'package:copilot/services/booking_service.dart';
import 'package:copilot/services/emergency_contact_service.dart';
import 'package:copilot/screens/safety/safety_center_screen.dart';
import 'package:copilot/widgets/sos_button.dart';
import 'package:copilot/services/route_monitoring_service.dart';
import 'package:copilot/screens/safety/sos_activation_screen.dart';
import 'package:intl/intl.dart';

class DriverActiveRideDashboard extends ConsumerStatefulWidget {
  final RideModel ride;

  const DriverActiveRideDashboard({super.key, required this.ride});

  @override
  ConsumerState<DriverActiveRideDashboard> createState() =>
      _DriverActiveRideDashboardState();
}

class _DriverActiveRideDashboardState
    extends ConsumerState<DriverActiveRideDashboard> {
  bool _hasShownPrompt = false;

  @override
  void initState() {
    super.initState();
    // Show prompt after a short delay if location sharing is not active
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowPrompt();
    });
  }

  Future<void> _checkAndShowPrompt() async {
    if (_hasShownPrompt) return;

    // Wait a bit for the stream to load
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    final liveAsync = ref.read(liveLocationStreamProvider(widget.ride.id));
    final live = await liveAsync.value;

    // Only show prompt if location sharing is not active
    if (live?.isSharingActive != true && mounted) {
      _hasShownPrompt = true;
      _showLocationSharingPrompt();
    }
  }

  void _showLocationSharingPrompt() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => LocationSharingPromptDialog(
        rideTitle:
            '${widget.ride.departureCity} → ${widget.ride.destinationCity}',
        onEnable: () {
          Navigator.of(context).pop();
          _toggleLocationSharing(true);
        },
        onSkip: () {
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Future<void> _toggleLocationSharing(bool enable) async {
    final controller = ref.read(liveLocationControllerProvider);

    try {
      if (enable) {
        // Start sharing - passengerIds will be fetched automatically
        await controller.start(widget.ride.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location sharing enabled'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        // Stop sharing
        await controller.stop(widget.ride.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location sharing disabled')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final liveAsync = ref.watch(liveLocationStreamProvider(widget.ride.id));
    final bookingsAsync = ref.watch(rideBookingsProvider(widget.ride.id));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Active Ride Dashboard'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.shield),
            tooltip: 'Safety Center',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SafetyCenterScreen()),
              );
            },
          ),
        ],
      ),
      floatingActionButton: SosButton(rideId: widget.ride.id),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ride Summary Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.ride.departureCity} → ${widget.ride.destinationCity}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 16,
                        color: Colors.grey[700],
                      ),
                      const SizedBox(width: 6),
                      Text(
                        DateFormat('MMM dd, yyyy').format(widget.ride.date),
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                      const SizedBox(width: 16),
                      Icon(
                        Icons.access_time,
                        size: 16,
                        color: Colors.grey[700],
                      ),
                      const SizedBox(width: 6),
                      Text(
                        widget.ride.time,
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.people, size: 16, color: Colors.grey[700]),
                      const SizedBox(width: 6),
                      Text(
                        '${widget.ride.availableSeats} seats available',
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // SOS Button - Always Visible (Long-press to activate)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  SosButton(rideId: widget.ride.id),
                  const SizedBox(height: 12),
                  Text(
                    'Long-press (1.5s) to activate SOS emergency alert',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Location Sharing Toggle Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        color: theme.colorScheme.primary,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Location Sharing',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      liveAsync.when(
                        loading: () => const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        error: (_, __) => const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 20,
                        ),
                        data: (live) {
                          final isActive = live?.isSharingActive == true;
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? Colors.green.withOpacity(0.1)
                                  : Colors.grey.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? Colors.green
                                        : Colors.grey,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isActive ? 'ON' : 'OFF',
                                  style: TextStyle(
                                    color: isActive
                                        ? Colors.green
                                        : Colors.grey,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  liveAsync.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (error, stack) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            const Icon(Icons.error_outline, color: Colors.red),
                            const SizedBox(height: 8),
                            Text(
                              'Error loading location status',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                    ),
                    data: (live) {
                      final isActive = live?.isSharingActive == true;
                      final permissionDenied = live?.permissionDenied == true;

                      return Column(
                        children: [
                          if (permissionDenied) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: Colors.orange[50],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.orange[200]!),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    color: Colors.orange[700],
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      live?.permissionError ??
                                          'Location permission denied. Please enable location access in device settings.',
                                      style: TextStyle(
                                        color: Colors.orange[900],
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  isActive
                                      ? 'Your location is being shared with confirmed passengers'
                                      : permissionDenied
                                      ? 'Location sharing is disabled due to permission issues'
                                      : 'Turn on location sharing to let passengers track your ride',
                                  style: TextStyle(
                                    color: Colors.grey[700],
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Switch(
                            value: isActive,
                            onChanged: permissionDenied
                                ? null
                                : (value) {
                                    _toggleLocationSharing(value);
                                  },
                            activeColor: Colors.green,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isActive
                                ? 'Location Sharing On'
                                : 'Location Sharing Off',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: isActive ? Colors.green : Colors.grey[600],
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (isActive) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          LiveTrackingScreen(ride: widget.ride),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.map, size: 18),
                                label: const Text('View on Map'),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Confirmed Passengers Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.people,
                        color: theme.colorScheme.primary,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Confirmed Passengers',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  bookingsAsync.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (error, stack) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'Error loading passengers',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ),
                    ),
                    data: (bookings) {
                      final confirmedBookings = bookings
                          .where((b) => b.status == 'confirmed')
                          .toList();

                      if (confirmedBookings.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.person_outline,
                                  size: 48,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'No confirmed passengers yet',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return Column(
                        children: confirmedBookings.map((booking) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey[200]!),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: theme.colorScheme.primary
                                      .withOpacity(0.1),
                                  child: booking.passengerPhoto.isNotEmpty
                                      ? ClipOval(
                                          child: Image.network(
                                            booking.passengerPhoto,
                                            width: 40,
                                            height: 40,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Icon(
                                              Icons.person,
                                              color: theme.colorScheme.primary,
                                            ),
                                          ),
                                        )
                                      : Icon(
                                          Icons.person,
                                          color: theme.colorScheme.primary,
                                        ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        booking.passengerName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${booking.seatsBooked} seat(s)',
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (liveAsync.value?.isSharingActive == true)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.location_on,
                                          size: 14,
                                          color: Colors.green[700],
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Can see location',
                                          style: TextStyle(
                                            color: Colors.green[700],
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Activity Log Section
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.history,
                        color: theme.colorScheme.primary,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Activity Log',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: ActivityLogWidget(rideId: widget.ride.id),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final updated = await showModalBottomSheet<bool>(
                        context: context,
                        isScrollControlled: true,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                        ),
                        builder: (_) => Padding(
                          padding: EdgeInsets.only(
                            bottom: MediaQuery.of(context).viewInsets.bottom,
                          ),
                          child: EditRideSheet(ride: widget.ride),
                        ),
                      );
                      if ((updated ?? false) && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Ride updated')),
                        );
                      }
                    },
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Edit Ride'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showSOSDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.sos, color: Colors.red, size: 28),
            SizedBox(width: 8),
            Text('SOS Emergency Alert'),
          ],
        ),
        content: const Text(
          'This will send an emergency alert to all your verified emergency contacts with your current location and trip details. Are you sure you want to send this alert?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await _sendSOSAlert(context, ref);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Send Alert'),
          ),
        ],
      ),
    );
  }

  Future<void> _sendSOSAlert(BuildContext context, WidgetRef ref) async {
    try {
      final contactService = EmergencyContactService();
      await contactService.sendEmergencyAlert(
        rideId: widget.ride.id,
        message:
            'Emergency SOS alert from ${widget.ride.departureCity} to ${widget.ride.destinationCity}',
        locationData: {
          'departureCity': widget.ride.departureCity,
          'destinationCity': widget.ride.destinationCity,
          'departureAddress': widget.ride.departureAddress,
          'destinationAddress': widget.ride.destinationAddress,
        },
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Emergency alert sent to all verified contacts'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending alert: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
