import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:ui' as ui;
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/models/review_model.dart';
import 'package:copilot/models/user_model.dart';
import 'package:copilot/models/booking_model.dart';
import 'package:copilot/models/city_offering_model.dart';
import 'package:copilot/providers/auth_provider.dart';
import 'package:copilot/providers/booking_provider.dart';
import 'package:copilot/services/review_service.dart';
import 'package:copilot/services/booking_service.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/utils/pricing.dart';
import 'package:copilot/screens/chat/chat_screen.dart';
import 'package:copilot/screens/profile/profile_completion_screen.dart';
import 'package:copilot/screens/auth/login_screen.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:copilot/services/directions_service.dart';
import 'package:copilot/utils/geo.dart';
import 'package:copilot/l10n/app_localizations.dart';

/// Ride Details screen matching the design from image 2222
class RideDetailScreen extends ConsumerStatefulWidget {
  final RideModel ride;

  const RideDetailScreen({super.key, required this.ride});

  @override
  ConsumerState<RideDetailScreen> createState() => _RideDetailScreenState();
}

class _RideDetailScreenState extends ConsumerState<RideDetailScreen> {
  int _selectedSeats = 1;
  bool _isBooking = false;
  List<ReviewModel> _reviews = [];
  UserModel? _driverUser;
  bool _loadingReviews = true;
  final MapController _mapController = MapController();
  double? _actualDistanceKm;
  int? _actualDurationSeconds;
  List<LatLng> _routePoints = [];
  bool _loadingRoute = false;
  // City selection for booking
  CityOffering? _selectedFromCity;
  CityOffering? _selectedToCity;

  @override
  void initState() {
    super.initState();
    _loadReviews();
    _loadDriverInfo();
    _loadRouteData();
  }

  Future<void> _loadRouteData() async {
    setState(() {
      _loadingRoute = true;
    });

    try {
      // Use stored polyline if available, otherwise fetch from API
      if (widget.ride.routePolyline.isNotEmpty) {
        final decoded = decodePolyline(widget.ride.routePolyline);
        _routePoints = decoded
            .map((coord) => LatLng(coord.lat, coord.lng))
            .toList();
        _actualDistanceKm = widget.ride.routeDistanceKm;

        // Fetch duration from API if not stored
        final directions = await DirectionsService().fetchRoute(
          fromLat: widget.ride.departureLat,
          fromLng: widget.ride.departureLng,
          toLat: widget.ride.destinationLat,
          toLng: widget.ride.destinationLng,
        );
        _actualDurationSeconds = directions.durationSeconds;
        _actualDistanceKm =
            directions.distanceKm; // Use API distance for accuracy
      } else {
        // Fetch route from API
        final directions = await DirectionsService().fetchRoute(
          fromLat: widget.ride.departureLat,
          fromLng: widget.ride.departureLng,
          toLat: widget.ride.destinationLat,
          toLng: widget.ride.destinationLng,
        );

        if (directions.polyline.isNotEmpty) {
          final decoded = decodePolyline(directions.polyline);
          _routePoints = decoded
              .map((coord) => LatLng(coord.lat, coord.lng))
              .toList();
        } else {
          // Fallback: just show start and end points
          _routePoints = [
            LatLng(widget.ride.departureLat, widget.ride.departureLng),
            LatLng(widget.ride.destinationLat, widget.ride.destinationLng),
          ];
        }
        _actualDistanceKm = directions.distanceKm;
        _actualDurationSeconds = directions.durationSeconds;
      }

      // Fit map bounds to show the entire route
      if (_routePoints.isNotEmpty && mounted) {
        final bounds = LatLngBounds.fromPoints(_routePoints);
        _mapController.fitCamera(
          CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(50)),
        );
      }
    } catch (e) {
      // Fallback to start and end points
      _routePoints = [
        LatLng(widget.ride.departureLat, widget.ride.departureLng),
        LatLng(widget.ride.destinationLat, widget.ride.destinationLng),
      ];
    } finally {
      if (mounted) {
        setState(() {
          _loadingRoute = false;
        });
      }
    }
  }

  Future<void> _loadReviews() async {
    try {
      final reviewService = ReviewService();
      final reviews = await reviewService.getUserReviews(
        widget.ride.driverId,
        limit: 10,
      );
      setState(() {
        _reviews = reviews;
        _loadingReviews = false;
      });
    } catch (e) {
      setState(() {
        _loadingReviews = false;
      });
    }
  }

  Future<void> _loadDriverInfo() async {
    final driverAsync = ref.read(userByIdProvider(widget.ride.driverId));
    driverAsync.whenData((user) {
      if (mounted) {
        setState(() {
          _driverUser = user;
        });
      }
    });
  }

  String _formatDuration() {
    if (_actualDurationSeconds != null && _actualDurationSeconds! > 0) {
      final hours = _actualDurationSeconds! ~/ 3600;
      final minutes = (_actualDurationSeconds! % 3600) ~/ 60;
      if (hours > 0) {
        return '${hours}h ${minutes}m';
      }
      return '${minutes}m';
    }
    // Fallback to estimated duration
    if (widget.ride.routeDistanceKm > 0) {
      final hours = (widget.ride.routeDistanceKm / 80).floor();
      final minutes = ((widget.ride.routeDistanceKm / 80 - hours) * 60).round();
      if (hours > 0) {
        return '${hours}h ${minutes}m';
      }
      return '${minutes}m';
    }
    return 'Calculating...';
  }

  String _formatDistance() {
    if (_actualDistanceKm != null && _actualDistanceKm! > 0) {
      // Convert km to miles for display
      final miles = _actualDistanceKm! * 0.621371;
      return '${miles.toStringAsFixed(0)} miles';
    }
    // Fallback to stored distance
    if (widget.ride.routeDistanceKm > 0) {
      final miles = widget.ride.routeDistanceKm * 0.621371;
      return '${miles.toStringAsFixed(0)} miles';
    }
    return 'Calculating...';
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final rideDate = DateTime(date.year, date.month, date.day);

    if (rideDate == today) {
      return 'Today';
    }
    return DateFormat('MMM d, yyyy').format(date);
  }

  String _formatTime(String time) {
    // Assuming time is in format like "2:30 PM"
    return time;
  }

  // Helper method to calculate age from date of birth
  int _calculateAge(DateTime dateOfBirth) {
    final now = DateTime.now();
    int age = now.year - dateOfBirth.year;
    if (now.month < dateOfBirth.month ||
        (now.month == dateOfBirth.month && now.day < dateOfBirth.day)) {
      age--;
    }
    return age;
  }

  List<String> _getAmenities() {
    final amenities = <String>[];
    // Only add amenities that are actually set by the driver
    if (widget.ride.hasAC) amenities.add('Air Conditioning');
    if (widget.ride.hasWiFi) amenities.add('WiFi');
    if (widget.ride.hasPhoneCharging) amenities.add('Phone Charging');
    if (widget.ride.hasLuggageSpace) amenities.add('Luggage Space');
    if (widget.ride.petFriendly) amenities.add('Pet Friendly');
    // Music System is shown if music preference is set to 'music'
    if (widget.ride.musicPreference == 'music' ||
        widget.ride.ambience == 'music') {
      amenities.add('Music System');
    }
    return amenities;
  }

  Future<void> _bookRide() async {
    // Check if user is authenticated (not guest)
    final currentUser = ref.read(authServiceProvider).currentUser;
    if (currentUser == null || currentUser.isAnonymous) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Please sign in to book a ride. Guest users can browse but cannot book rides.',
            ),
            backgroundColor: AppColors.warning,
            action: SnackBarAction(
              label: 'Sign In',
              textColor: AppColors.cardWhite,
              onPressed: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              },
            ),
          ),
        );
      }
      return;
    }

    // Check if user profile is complete
    final userData = ref.read(currentUserDataProvider).value;
    if (userData == null ||
        userData.name.trim().isEmpty ||
        userData.email.trim().isEmpty ||
        userData.gender.isEmpty ||
        userData.dateOfBirth == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Please complete your profile before booking a ride',
            ),
            backgroundColor: AppColors.warning,
            action: SnackBarAction(
              label: 'Complete Profile',
              textColor: AppColors.cardWhite,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ProfileCompletionScreen(),
                  ),
                );
              },
            ),
          ),
        );
      }
      return;
    }

    // Check age requirement (must be 18+)
    final age = _calculateAge(userData.dateOfBirth!);
    if (age < 18) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n != null
                  ? '${l10n.ageRestrictionBook(age)}. ${l10n.currentlyAge(age)}.'
                  : 'You must be at least 18 years old to book a ride. You are currently $age years old.',
            ),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 4),
          ),
        );
      }
      return;
    }
    if (_isBooking) return;

    setState(() {
      _isBooking = true;
    });

    try {
      final userData = await ref
          .read(authServiceProvider)
          .getCurrentUserDataOnce();
      if (userData == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('User data not found')));
        return;
      }

      // Check if user is trying to book their own ride
      if (widget.ride.driverId == userData.id) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You cannot book your own ride'),
            backgroundColor: AppColors.warning,
          ),
        );
        return;
      }

      // Determine actual from/to cities based on selection
      final String actualDepartureCity;
      final String actualDestinationCity;
      final double actualDepartureLat;
      final double actualDepartureLng;
      final double actualDestinationLat;
      final double actualDestinationLng;

      if (_selectedFromCity != null) {
        actualDepartureCity = _selectedFromCity!.cityName;
        actualDepartureLat = _selectedFromCity!.lat;
        actualDepartureLng = _selectedFromCity!.lng;
      } else {
        actualDepartureCity = widget.ride.departureCity;
        actualDepartureLat = widget.ride.departureLat;
        actualDepartureLng = widget.ride.departureLng;
      }

      if (_selectedToCity != null) {
        actualDestinationCity = _selectedToCity!.cityName;
        actualDestinationLat = _selectedToCity!.lat;
        actualDestinationLng = _selectedToCity!.lng;
      } else {
        actualDestinationCity = widget.ride.destinationCity;
        actualDestinationLat = widget.ride.destinationLat;
        actualDestinationLng = widget.ride.destinationLng;
      }

      final distanceKm = haversineKm(
        lat1: actualDepartureLat,
        lon1: actualDepartureLng,
        lat2: actualDestinationLat,
        lon2: actualDestinationLng,
      );

      final booking = BookingModel(
        id: '',
        rideId: widget.ride.id,
        passengerId: userData.id,
        driverId: widget.ride.driverId,
        passengerName: userData.name,
        passengerPhoto: userData.photoUrl,
        passengerRating: userData.rating,
        departureCity: actualDepartureCity,
        destinationCity: actualDestinationCity,
        date: widget.ride.date,
        time: widget.ride.time,
        seatsBooked: _selectedSeats,
        totalPrice: widget.ride.pricePerSeat * _selectedSeats,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final bookingService = ref.read(bookingServiceProvider);
      await bookingService.createBookingRequest(booking);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking request sent successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        // Provide user-friendly error messages
        String errorMessage = 'Failed to book ride';
        final errorString = e.toString().toLowerCase();

        if (errorString.contains('already have a booking')) {
          errorMessage = 'You already have a booking for this ride';
        } else if (errorString.contains('not enough seats')) {
          errorMessage =
              'Not enough seats available. Please try booking fewer seats.';
        } else if (errorString.contains('already passed') ||
            errorString.contains('less than 30 minutes')) {
          errorMessage = 'This ride is no longer available for booking';
        } else if (errorString.contains('not available')) {
          errorMessage = 'This ride is not available for booking';
        } else if (errorString.contains('cannot book your own')) {
          errorMessage = 'You cannot book your own ride';
        } else {
          errorMessage = 'Unable to book ride. Please try again.';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isBooking = false;
        });
      }
    }
  }

  Future<void> _callDriver() async {
    final currentUser = ref.read(authServiceProvider).currentUser;
    if (currentUser == null) return;

    // Check if user has a confirmed booking for this ride
    final bookingService = ref.read(bookingServiceProvider);
    final booking = await bookingService.getBookingByPassengerAndRide(
      currentUser.uid,
      widget.ride.id,
    );

    // Only allow call if booking is confirmed
    if (booking == null || booking.status != 'confirmed') {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            title: Row(
              children: [
                Icon(Icons.info_outline, color: AppColors.warning, size: 24),
                const SizedBox(width: AppSpacing.sm),
                const Text('Call Not Available'),
              ],
            ),
            content: const Text(
              'You can only call the driver after your ride booking is confirmed. Please wait for the driver to confirm your booking request.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      return;
    }

    if (_driverUser?.phone == null) return;
    final uri = Uri.parse('tel:${_driverUser!.phone}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _messageDriver() async {
    final currentUser = ref.read(authServiceProvider).currentUser;
    if (currentUser == null) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          otherUserId: widget.ride.driverId,
          otherUserName: widget.ride.driverName,
          otherUserPhoto: widget.ride.driverPhoto,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final distanceKm = haversineKm(
      lat1: widget.ride.departureLat,
      lon1: widget.ride.departureLng,
      lat2: widget.ride.destinationLat,
      lon2: widget.ride.destinationLng,
    );
    final amenities = _getAmenities();
    final driverUserAsync = ref.watch(userByIdProvider(widget.ride.driverId));

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.cardWhite,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Ride Details', style: AppTypography.titleLarge),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Route Overview with Map
                  Container(
                    height: 200,
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      boxShadow: AppShadows.cardShadow,
                    ),
                    child: _loadingRoute
                        ? Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primaryGreen,
                            ),
                          )
                        : Stack(
                            children: [
                              FlutterMap(
                                mapController: _mapController,
                                options: MapOptions(
                                  initialCenter: _routePoints.isNotEmpty
                                      ? _routePoints.first
                                      : LatLng(
                                          widget.ride.departureLat,
                                          widget.ride.departureLng,
                                        ),
                                  initialZoom: _routePoints.length > 2
                                      ? 8.0
                                      : 10.0,
                                  interactionOptions: const InteractionOptions(
                                    flags:
                                        InteractiveFlag.all &
                                        ~InteractiveFlag
                                            .rotate, // Enable all interactions except rotation
                                  ),
                                  minZoom: 5.0,
                                  maxZoom: 18.0,
                                ),
                                children: [
                                  // Google Road map tiles (standard view like BlaBlaCar)
                                  TileLayer(
                                    urlTemplate:
                                        'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                                    subdomains: const ['0', '1', '2', '3'],
                                    userAgentPackageName: 'com.copilot.app',
                                    maxZoom: 19,
                                  ),
                                  // Route polyline (solid blue line like BlaBlaCar)
                                  if (_routePoints.length > 1)
                                    PolylineLayer(
                                      polylines: [
                                        Polyline(
                                          points: _routePoints,
                                          strokeWidth: 5.0,
                                          color: const Color(
                                            0xFF4285F4,
                                          ), // Google Blue
                                          borderStrokeWidth: 0,
                                        ),
                                      ],
                                    ),
                                  // Markers for source and destination
                                  MarkerLayer(
                                    markers: [
                                      // Source marker - Blue circle with white dot (BlaBlaCar style)
                                      Marker(
                                        point: LatLng(
                                          widget.ride.departureLat,
                                          widget.ride.departureLng,
                                        ),
                                        width: 32,
                                        height: 32,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: const Color(
                                              0xFF4285F4,
                                            ), // Google Blue
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 3,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(
                                                  0.2,
                                                ),
                                                blurRadius: 4,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Container(
                                            margin: const EdgeInsets.all(6),
                                            decoration: const BoxDecoration(
                                              color: Colors.white,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Destination marker - Teardrop pin (BlaBlaCar style)
                                      Marker(
                                        point: LatLng(
                                          widget.ride.destinationLat,
                                          widget.ride.destinationLng,
                                        ),
                                        width: 32,
                                        height: 48,
                                        alignment: Alignment.topCenter,
                                        child: CustomPaint(
                                          size: const Size(32, 48),
                                          painter: _TeardropPinPainter(),
                                        ),
                                      ),
                                    ],
                                  ),
                                  // City name labels
                                  RichAttributionWidget(
                                    alignment: AttributionAlignment.bottomRight,
                                    attributions: [
                                      TextSourceAttribution(
                                        'Google',
                                        onTap: () {},
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              // City name overlays (BlaBlaCar style - positioned near markers)
                              // Source label - positioned above the blue circle marker
                              Positioned(
                                top: 20,
                                left: 20,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(6),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.15),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    widget.ride.departureCity,
                                    style: AppTypography.labelMedium.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: const Color(
                                        0xFF4285F4,
                                      ), // Match blue marker
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                              // Destination label - positioned above the teardrop pin
                              Positioned(
                                bottom: 50,
                                right: 20,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(6),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.15),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    widget.ride.destinationCity,
                                    style: AppTypography.labelMedium.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: const Color(
                                        0xFF00695C,
                                      ), // Dark teal to match pin
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),

                  // Trip Summary Card
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      boxShadow: AppShadows.cardShadow,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          _formatDuration(),
                          style: AppTypography.bodyMedium,
                        ),
                        const Spacer(),
                        Text(
                          _formatDistance(),
                          style: AppTypography.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Driver Information
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            // Profile Picture with Verification
                            Stack(
                              children: [
                                Builder(
                                  builder: (context) {
                                    // Use current driver photo from user document, fallback to ride photo
                                    final driverPhoto = driverUserAsync.when(
                                      data: (driverUser) =>
                                          (driverUser?.photoUrl.isNotEmpty ??
                                              false)
                                          ? driverUser!.photoUrl
                                          : widget.ride.driverPhoto,
                                      loading: () => widget.ride.driverPhoto,
                                      error: (_, __) => widget.ride.driverPhoto,
                                    );
                                    return CircleAvatar(
                                      radius: 32,
                                      backgroundColor:
                                          AppColors.backgroundPastel,
                                      backgroundImage: driverPhoto.isNotEmpty
                                          ? NetworkImage(driverPhoto)
                                          : null,
                                      child: driverPhoto.isEmpty
                                          ? Text(
                                              widget.ride.driverName.isNotEmpty
                                                  ? widget.ride.driverName[0]
                                                        .toUpperCase()
                                                  : '?',
                                              style: AppTypography.titleLarge
                                                  .copyWith(
                                                    color:
                                                        AppColors.primaryGreen,
                                                  ),
                                            )
                                          : null,
                                    );
                                  },
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: AppColors.success,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.cardWhite,
                                        width: 2,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.check,
                                      size: 12,
                                      color: AppColors.cardWhite,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        widget.ride.driverName,
                                        style: AppTypography.titleLarge
                                            .copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryGreen,
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: Text(
                                          'Pro',
                                          style: AppTypography.labelSmall
                                              .copyWith(
                                                color: AppColors.cardWhite,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      ...List.generate(5, (index) {
                                        return Icon(
                                          Icons.star,
                                          size: 16,
                                          color:
                                              index <
                                                  widget.ride.driverRating
                                                      .floor()
                                              ? AppColors.warning
                                              : AppColors.textTertiary,
                                        );
                                      }),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${widget.ride.driverRating.toStringAsFixed(1)} (${_driverUser?.totalRatings ?? 127} reviews)',
                                        style: AppTypography.bodySmall,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  driverUserAsync.when(
                                    data: (user) => Text(
                                      'Member since ${DateFormat('yyyy').format(user?.createdAt ?? DateTime.now())} • ${user?.totalRides ?? 450}+ trips',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    loading: () => const SizedBox.shrink(),
                                    error: (_, __) => const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        // Message and Call Buttons
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _messageDriver,
                                icon: const Icon(
                                  Icons.message_outlined,
                                  size: 18,
                                ),
                                label: const Text('Message'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.textPrimary,
                                  side: const BorderSide(
                                    color: AppColors.borderLight,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.md,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _callDriver,
                                icon: const Icon(
                                  Icons.phone_outlined,
                                  size: 18,
                                ),
                                label: const Text('Call'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.textPrimary,
                                  side: const BorderSide(
                                    color: AppColors.borderLight,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.md,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Trip Details
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Trip Details',
                          style: AppTypography.titleLarge.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryGreen,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Container(
                                  width: 2,
                                  height: 40,
                                  color: AppColors.borderLight,
                                ),
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: AppColors.error,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Pickup',
                                        style: AppTypography.labelSmall,
                                      ),
                                      Text(
                                        widget.ride.departureAddress.isNotEmpty
                                            ? widget.ride.departureAddress
                                            : widget.ride.departureCity,
                                        style: AppTypography.bodyMedium
                                            .copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      Text(
                                        '${_formatDate(widget.ride.date)}, ${_formatTime(widget.ride.time)}',
                                        style: AppTypography.bodySmall.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Drop-off',
                                        style: AppTypography.labelSmall,
                                      ),
                                      Text(
                                        widget
                                                .ride
                                                .destinationAddress
                                                .isNotEmpty
                                            ? widget.ride.destinationAddress
                                            : widget.ride.destinationCity,
                                        style: AppTypography.bodyMedium
                                            .copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      Text(
                                        '${_formatDate(widget.ride.date)}, ${_formatTime(widget.ride.time)}',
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
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Vehicle Information
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Vehicle',
                          style: AppTypography.titleLarge.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Icon(
                              Icons.directions_car,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.ride.vehicleModel,
                                    style: AppTypography.bodyMedium.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${widget.ride.numberPlate} - ${widget.ride.vehicleColor.isNotEmpty ? widget.ride.vehicleColor : "Silver"}',
                                    style: AppTypography.bodySmall.copyWith(
                                      color: AppColors.textSecondary,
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
                  const SizedBox(height: AppSpacing.xl),

                  // Amenities
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Amenities',
                          style: AppTypography.titleLarge.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.sm,
                          children: amenities.map((amenity) {
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryGreen,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(amenity, style: AppTypography.bodyMedium),
                              ],
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Preferences
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Preferences',
                          style: AppTypography.titleLarge.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _PreferenceRow(
                          label: 'Smoking',
                          value: widget.ride.smokingAllowed
                              ? 'Allowed'
                              : 'Not Allowed',
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _PreferenceRow(
                          label: 'Music',
                          value: widget.ride.musicPreference == 'music'
                              ? 'Allowed'
                              : widget.ride.musicPreference == 'silent'
                              ? 'Not Allowed'
                              : 'Not Allowed',
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _PreferenceRow(
                          label: 'Conversation',
                          value: widget.ride.musicPreference == 'conversation'
                              ? 'Talkative'
                              : widget.ride.musicPreference == 'silent'
                              ? 'Quiet'
                              : 'Quiet',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Reviews
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Reviews',
                          style: AppTypography.titleLarge.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (_loadingReviews)
                          const Center(child: CircularProgressIndicator())
                        else if (_reviews.isEmpty)
                          Text(
                            'No reviews yet',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          )
                        else
                          ..._reviews
                              .take(3)
                              .map((review) => _ReviewCard(review: review)),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),

          // City Selection Section (if city offerings available)
          if (widget.ride.cityOfferings.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                boxShadow: AppShadows.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.location_city,
                        size: 20,
                        color: AppColors.primaryGreen,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'Available Cities',
                        style: AppTypography.titleMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'You can book from/to these cities along the route:',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // From City Selection
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundLight,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: _selectedFromCity != null
                            ? AppColors.primaryGreen
                            : AppColors.borderLight,
                        width: _selectedFromCity != null ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'From',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        DropdownButton<CityOffering>(
                          value: _selectedFromCity,
                          isExpanded: true,
                          hint: Text(
                            widget.ride.departureCity,
                            style: AppTypography.bodyMedium,
                          ),
                          underline: const SizedBox(),
                          items: [
                            // Main source
                            DropdownMenuItem<CityOffering>(
                              value: null,
                              child: Text(
                                widget.ride.departureCity,
                                style: AppTypography.bodyMedium,
                              ),
                            ),
                            // City offerings
                            ...widget.ride.cityOfferings
                                .where((c) => c.driverOffersRide)
                                .map(
                                  (city) => DropdownMenuItem<CityOffering>(
                                    value: city,
                                    child: Text(
                                      city.cityName,
                                      style: AppTypography.bodyMedium,
                                    ),
                                  ),
                                ),
                          ],
                          onChanged: (city) {
                            setState(() {
                              _selectedFromCity = city;
                              // Ensure to city is after from city
                              if (_selectedToCity != null && city != null) {
                                if (_selectedToCity!.order <= city.order) {
                                  _selectedToCity = null;
                                }
                              }
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // To City Selection
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundLight,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: _selectedToCity != null
                            ? AppColors.primaryGreen
                            : AppColors.borderLight,
                        width: _selectedToCity != null ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'To',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        DropdownButton<CityOffering>(
                          value: _selectedToCity,
                          isExpanded: true,
                          hint: Text(
                            widget.ride.destinationCity,
                            style: AppTypography.bodyMedium,
                          ),
                          underline: const SizedBox(),
                          items: [
                            // Main destination
                            DropdownMenuItem<CityOffering>(
                              value: null,
                              child: Text(
                                widget.ride.destinationCity,
                                style: AppTypography.bodyMedium,
                              ),
                            ),
                            // City offerings (only those after selected from city)
                            ...widget.ride.cityOfferings
                                .where(
                                  (c) =>
                                      c.driverOffersRide &&
                                      (_selectedFromCity == null ||
                                          c.order > _selectedFromCity!.order),
                                )
                                .map(
                                  (city) => DropdownMenuItem<CityOffering>(
                                    value: city,
                                    child: Text(
                                      city.cityName,
                                      style: AppTypography.bodyMedium,
                                    ),
                                  ),
                                ),
                          ],
                          onChanged: (city) {
                            setState(() {
                              _selectedToCity = city;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Booking Footer
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              boxShadow: AppShadows.cardShadow,
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Price',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '₹${(widget.ride.pricePerSeat * _selectedSeats).toStringAsFixed(0)} / seat',
                            style: AppTypography.titleMedium.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.people_outline,
                            color: AppColors.textSecondary,
                            size: 20,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${widget.ride.availableSeats} seats available',
                            style: AppTypography.bodyMedium,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // Check if this is user's own ride
                  ref
                      .watch(currentUserDataProvider)
                      .when(
                        data: (userData) {
                          final isOwnRide =
                              userData != null &&
                              widget.ride.driverId == userData.id;

                          if (isOwnRide) {
                            return Container(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              decoration: BoxDecoration(
                                color: AppColors.warning.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                border: Border.all(
                                  color: AppColors.warning,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    color: AppColors.warning,
                                    size: 20,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Text(
                                    'This is your ride',
                                    style: AppTypography.labelLarge.copyWith(
                                      color: AppColors.warning,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          return SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _isBooking ? null : _bookRide,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryGreenDark,
                                foregroundColor: AppColors.cardWhite,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.md,
                                  ),
                                ),
                              ),
                              child: _isBooking
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              AppColors.cardWhite,
                                            ),
                                      ),
                                    )
                                  : Text(
                                      'Book a Seat',
                                      style: AppTypography.labelLarge.copyWith(
                                        color: AppColors.cardWhite,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          );
                        },
                        loading: () => const SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (_, __) => SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isBooking ? null : _bookRide,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryGreenDark,
                              foregroundColor: AppColors.cardWhite,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                              ),
                            ),
                            child: _isBooking
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        AppColors.cardWhite,
                                      ),
                                    ),
                                  )
                                : Text(
                                    'Book a Seat',
                                    style: AppTypography.labelLarge.copyWith(
                                      color: AppColors.cardWhite,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  final String label;
  final String value;

  const _PreferenceRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.bodyMedium),
        Text(
          value,
          style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final ReviewModel review;

  const _ReviewCard({required this.review});

  String _formatTimeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'minute' : 'minutes'} ago';
    }
    return 'Just now';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.backgroundPastel,
                backgroundImage: review.reviewerPhotoUrl.isNotEmpty
                    ? NetworkImage(review.reviewerPhotoUrl)
                    : null,
                child: review.reviewerPhotoUrl.isEmpty
                    ? Text(
                        review.reviewerName.isNotEmpty
                            ? review.reviewerName[0].toUpperCase()
                            : '?',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.primaryGreen,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.reviewerName,
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Row(
                      children: List.generate(5, (index) {
                        return Icon(
                          Icons.star,
                          size: 14,
                          color: index < review.rating
                              ? AppColors.warning
                              : AppColors.textTertiary,
                        );
                      }),
                    ),
                  ],
                ),
              ),
              Text(
                _formatTimeAgo(review.createdAt),
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          if (review.comment != null && review.comment!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(review.comment!, style: AppTypography.bodyMedium),
          ],
        ],
      ),
    );
  }
}

/// Custom painter for teardrop-shaped destination pin (BlaBlaCar style)
class _TeardropPinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color =
          const Color(0xFF00695C) // Dark teal color
      ..style = PaintingStyle.fill;

    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.3)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 3);

    // Draw teardrop shape - use ui.Path explicitly to avoid conflict with latlong2 Path
    final path = ui.Path();
    final centerX = size.width / 2;
    final radius = size.width / 2 - 2;

    // Top circle part
    path.addArc(
      Rect.fromCircle(center: Offset(centerX, radius), radius: radius),
      -3.14159, // Start from top
      3.14159 * 2, // Full circle
    );

    // Bottom point
    path.lineTo(centerX, size.height);
    path.close();

    // Draw shadow first
    canvas.save();
    canvas.translate(1, 2);
    canvas.drawPath(path, shadowPaint);
    canvas.restore();

    // Draw main teardrop
    canvas.drawPath(path, paint);

    // Add white border
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
