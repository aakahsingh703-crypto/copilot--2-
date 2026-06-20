import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/screens/home/home_screen.dart';
import 'package:copilot/screens/bookings/bookings_screen.dart';
import 'package:copilot/screens/chat/messages_list_screen.dart';
import 'package:copilot/screens/profile/profile_screen.dart';
import 'package:copilot/providers/auth_provider.dart';
import 'package:copilot/providers/booking_provider.dart';
import 'package:copilot/providers/ride_provider.dart';
import 'package:copilot/services/trip_reminder_service.dart';
import 'package:copilot/widgets/design_system/app_bottom_nav.dart';
import 'dart:async';

final tripReminderServiceProvider = Provider<TripReminderService>((ref) {
  return TripReminderService();
});

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  int _currentIndex = 0;
  Timer? _expiredBookingsTimer;
  Timer? _tripReminderTimer;

  // Screens for bottom navigation
  final List<Widget> _screens = [
    const HomeScreen(),
    const BookingsScreen(), // Rides
    const MessagesListScreen(), // Messages
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // Check for expired bookings every 5 minutes
    _expiredBookingsTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => _checkExpiredBookings(),
    );
    // Check trip reminders every 10 minutes
    _tripReminderTimer = Timer.periodic(
      const Duration(minutes: 10),
      (_) => _checkTripReminders(),
    );
    // Also check immediately on app start
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkExpiredBookings();
      _checkTripReminders();
      _cleanupExpiredRides();
    });
  }

  Future<void> _cleanupExpiredRides() async {
    try {
      final rideService = ref.read(rideServiceProvider);
      final driverId = _currentUserId;
      if (driverId == null || driverId.isEmpty) return;
      // Start periodic expiration check and run cleanup immediately
      rideService.startExpirationCheck(driverId);
    } catch (e) {
      // Silently handle errors - this is a background process
      print('Error cleaning up expired rides: $e');
    }
  }

  @override
  void dispose() {
    _expiredBookingsTimer?.cancel();
    _tripReminderTimer?.cancel();
    // Stop expiration check when screen is disposed
    try {
      final rideService = ref.read(rideServiceProvider);
      rideService.stopExpirationCheck();
    } catch (e) {
      // Ignore errors during dispose
    }
    super.dispose();
  }

  Future<void> _checkExpiredBookings() async {
    try {
      final bookingService = ref.read(bookingServiceProvider);
      await bookingService.checkAndCancelExpiredBookings();
    } catch (e) {
      // Silently handle errors - this is a background process
      print('Error checking expired bookings: $e');
    }
  }

  Future<void> _checkTripReminders() async {
    try {
      final tripReminderService = ref.read(tripReminderServiceProvider);
      await tripReminderService.checkAndSendTripReminders();
    } catch (e) {
      // Silently handle errors - this is a background process
      print('Error checking trip reminders: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() => _currentIndex = index);
        },
      ),
    );
  }

  String? get _currentUserId {
    final authState = ref.read(authStateProvider);
    return authState.maybeWhen(
      data: (user) => user?.uid,
      orElse: () => null,
    );
  }
}
