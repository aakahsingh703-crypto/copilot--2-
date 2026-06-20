import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/providers/auth_provider.dart';
import 'package:copilot/providers/ride_provider.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:intl/intl.dart';
import 'package:copilot/screens/profile/profile_screen.dart';
import 'package:copilot/screens/bookings/bookings_screen.dart';
import 'package:copilot/screens/home/home_screen.dart';
import 'package:copilot/screens/home/map_view_screen.dart';
import 'package:copilot/models/place_suggestion.dart';
import 'package:copilot/services/location_service.dart';
import 'dart:async';
import 'package:copilot/utils/pricing.dart';
import 'package:copilot/services/directions_service.dart';
import 'package:copilot/utils/login_prompt.dart';
import 'package:copilot/screens/auth/login_screen.dart';
import 'package:copilot/screens/auth/signup_screen.dart';
import 'package:copilot/utils/post_ride_colors.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/widgets/location_search_field.dart';
import 'package:flutter/rendering.dart';
import 'package:copilot/providers/vehicle_provider.dart';
import 'package:copilot/services/profile_service.dart';
import 'package:copilot/models/vehicle_model.dart';
import 'package:copilot/screens/profile/edit_vehicle_screen.dart';
import 'package:copilot/l10n/app_localizations.dart';
import 'package:copilot/services/directions_service.dart';
import 'package:copilot/models/city_offering_model.dart';
import 'package:copilot/screens/rides/route_selection_screen.dart';

class PostRideScreen extends ConsumerStatefulWidget {
  final RouteOption? selectedRoute;
  final List<CityOffering>? cityOfferings;
  final double? fromLat;
  final double? fromLng;
  final double? toLat;
  final double? toLng;
  final String? fromAddress;
  final String? toAddress;
  final List<({double lat, double lng})>? waypoints;

  const PostRideScreen({
    super.key,
    this.selectedRoute,
    this.cityOfferings,
    this.fromLat,
    this.fromLng,
    this.toLat,
    this.toLng,
    this.fromAddress,
    this.toAddress,
    this.waypoints,
  });

  // Named constructor for when coming from route selection
  const PostRideScreen.withRouteData({
    super.key,
    required RouteOption selectedRoute,
    required List<CityOffering> cityOfferings,
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
    required String fromAddress,
    required String toAddress,
    List<({double lat, double lng})>? waypoints,
  }) : selectedRoute = selectedRoute,
       cityOfferings = cityOfferings,
       fromLat = fromLat,
       fromLng = fromLng,
       toLat = toLat,
       toLng = toLng,
       fromAddress = fromAddress,
       toAddress = toAddress,
       waypoints = waypoints;

  @override
  ConsumerState<PostRideScreen> createState() => _PostRideScreenState();
}

class _PostRideScreenState extends ConsumerState<PostRideScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _fromController = TextEditingController();
  final _toController = TextEditingController();
  final _priceController = TextEditingController();
  final _vehicleController = TextEditingController();
  final _plateController = TextEditingController();
  final _scrollController = ScrollController();

  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  int _selectedSeats = 2;
  bool _hasAC = false;
  bool _petFriendly = false;
  String _ambience = 'music';
  bool _hasWiFi = false;
  bool _hasPhoneCharging = false;
  bool _hasLuggageSpace = false;
  PlaceSuggestion? _fromPlace;
  PlaceSuggestion? _toPlace;
  bool _isLoading = false;
  double _distanceKm = 0.0;
  double _maxPricePerSeat = 0.0;
  double _suggestedPricePerSeat = 0.0;
  double _finalSegmentDistanceKm =
      0.0; // Distance from last stop to destination
  double _finalSegmentPricePerSeat = 0.0;

  // Enhanced features
  bool _isRepeat = true;
  List<int> _selectedRepeatDays = [3, 5]; // Wed and Fri
  String _paymentMethod = 'cash';
  String _currency = 'INR';
  List<String> _invitedFriendIds = [];

  // Extended features for comprehensive ride publishing
  bool _isRoundTrip = false;
  DateTime? _returnDate;
  TimeOfDay? _returnTime;
  bool _isPriceNegotiable = false;
  bool _allowsSmallBag = true;
  bool _allowsMediumBag = true;
  bool _allowsLargeLuggage = false;
  bool _allowsNoLuggage = true;
  bool _acceptsDetours = false;
  double _maxDetourKm = 0.0;
  bool _detourAffectsPricing = false;
  final _vehicleColorController = TextEditingController();
  final _seatLayoutController = TextEditingController();
  String _selectedVehicleId = '';
  VehicleModel? _currentVehicle;
  bool _vehicleLoaded = false;
  bool _smokingAllowed = false;
  bool _womenOnly = false;
  bool _instantBooking = true; // New field for instant booking
  String _musicPreference = 'music';
  List<IntermediateStop> _intermediateStops = [];
  final _customNotesController = TextEditingController();
  String _cancellationPolicy = 'moderate';
  String? _draftId;
  String? _routePolyline;
  RouteOption? _selectedRoute;
  List<CityOffering> _cityOfferings = [];

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _priceController.text = '45';
    _selectedSeats = 3;

    // Animation setup
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();

    // Load vehicle from profile
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadVehicleFromProfile();
      // If route data is provided (from route selection), populate fields
      if (widget.selectedRoute != null) {
        _selectedRoute = widget.selectedRoute;
        _cityOfferings = widget.cityOfferings ?? [];
        if (_fromPlace == null && widget.fromAddress != null) {
          _fromPlace = PlaceSuggestion(
            placeId: '',
            primaryText: widget.fromAddress!.split(',').first.trim(),
            fullAddress: widget.fromAddress!,
            latitude: widget.fromLat ?? 0.0,
            longitude: widget.fromLng ?? 0.0,
          );
          _fromController.text = widget.fromAddress!;
        }
        if (_toPlace == null && widget.toAddress != null) {
          _toPlace = PlaceSuggestion(
            placeId: '',
            primaryText: widget.toAddress!.split(',').first.trim(),
            fullAddress: widget.toAddress!,
            latitude: widget.toLat ?? 0.0,
            longitude: widget.toLng ?? 0.0,
          );
          _toController.text = widget.toAddress!;
        }
        if (_selectedRoute != null) {
          _routePolyline = _selectedRoute!.polyline;
          _distanceKm = _selectedRoute!.distanceKm;
        }
      }
    });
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

  Future<void> _loadVehicleFromProfile() async {
    try {
      final authService = ref.read(authServiceProvider);
      final user = authService.currentUser;
      if (user == null) {
        setState(() {
          _vehicleLoaded = true;
        });
        return;
      }

      final profileService = ref.read(profileServiceProvider);
      // Try to get default vehicle first
      VehicleModel? vehicle = await profileService.getDefaultVehicle(user.uid);

      // If no default vehicle, get the first vehicle
      if (vehicle == null) {
        final vehicles = await profileService.getUserVehicles(user.uid);
        if (vehicles.isNotEmpty) {
          vehicle = vehicles.first;
        }
      }

      if (mounted) {
        setState(() {
          if (vehicle != null) {
            _currentVehicle = vehicle;
            _selectedVehicleId = vehicle.id;
            _vehicleController.text = '${vehicle.brand} ${vehicle.model}';
            _plateController.text = vehicle.registrationNumber;
            _vehicleColorController.text = vehicle.color;
            _seatLayoutController.text = vehicle.seatingLayout ?? '2+2';
          }
          _vehicleLoaded = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _vehicleLoaded = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    _priceController.dispose();
    _vehicleController.dispose();
    _plateController.dispose();
    _vehicleColorController.dispose();
    _seatLayoutController.dispose();
    _customNotesController.dispose();
    _scrollController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _recalculatePricing() async {
    if (_fromPlace != null && _toPlace != null && _selectedSeats > 0) {
      try {
        double totalDistanceKm = 0.0;
        String combinedPolyline = '';

        // Check if there are intermediate stops
        if (_intermediateStops.isNotEmpty) {
          // Sort stops by order
          final sortedStops = List<IntermediateStop>.from(_intermediateStops)
            ..sort((a, b) => a.order.compareTo(b.order));

          // Build waypoints list
          final waypoints = sortedStops
              .map((stop) => (lat: stop.lat, lng: stop.lng))
              .toList();

          // Fetch multi-stop route
          final directions = await DirectionsService().fetchMultiStopRoute(
            fromLat: _fromPlace!.latitude,
            fromLng: _fromPlace!.longitude,
            toLat: _toPlace!.latitude,
            toLng: _toPlace!.longitude,
            waypoints: waypoints,
          );

          totalDistanceKm = directions.distanceKm;
          combinedPolyline = directions.polyline;

          // Calculate segment distances and update stops with prices
          final segmentDistances = await DirectionsService()
              .calculateSegmentDistances(
                fromLat: _fromPlace!.latitude,
                fromLng: _fromPlace!.longitude,
                toLat: _toPlace!.latitude,
                toLng: _toPlace!.longitude,
                waypoints: waypoints,
              );

          // Update intermediate stops with segment distances and prices
          // segmentDistances includes: [source->stop1, stop1->stop2, ..., stopN->destination]
          final updatedStops = <IntermediateStop>[];
          for (int i = 0; i < sortedStops.length; i++) {
            // Each stop shows the distance from previous point to this stop
            final segmentDist = segmentDistances[i];
            final segmentPrice = computeSuggestedPricePerSeat(
              distanceKm: segmentDist,
              seats: _selectedSeats,
            );
            updatedStops.add(
              sortedStops[i].copyWith(
                segmentDistanceKm: segmentDist,
                segmentPricePerSeat: segmentPrice,
              ),
            );
          }

          // Calculate final segment (last stop to destination)
          if (sortedStops.isNotEmpty) {
            final finalSegmentDist = segmentDistances.last;
            _finalSegmentDistanceKm = finalSegmentDist;
            _finalSegmentPricePerSeat = computeSuggestedPricePerSeat(
              distanceKm: finalSegmentDist,
              seats: _selectedSeats,
            );
          } else {
            _finalSegmentDistanceKm = 0.0;
            _finalSegmentPricePerSeat = 0.0;
          }

          if (mounted) {
            setState(() {
              _intermediateStops = updatedStops;
            });
          }
        } else {
          // No intermediate stops, use simple route
          final directions = await DirectionsService().fetchRoute(
            fromLat: _fromPlace!.latitude,
            fromLng: _fromPlace!.longitude,
            toLat: _toPlace!.latitude,
            toLng: _toPlace!.longitude,
          );
          totalDistanceKm = directions.distanceKm;
          combinedPolyline = directions.polyline;
          _finalSegmentDistanceKm = 0.0;
          _finalSegmentPricePerSeat = 0.0;
        }

        _routePolyline = combinedPolyline;

        // Calculate recommended price: total distance * 2.5 / seats
        final recommendedP = computeSuggestedPricePerSeat(
          distanceKm: totalDistanceKm,
          seats: _selectedSeats,
        );
        // Maximum price is the same as recommended (distance * 2.5 / seats)
        final maxP = computeMaxPricePerSeat(
          distanceKm: totalDistanceKm,
          seats: _selectedSeats,
        );

        if (mounted) {
          setState(() {
            _distanceKm = totalDistanceKm;
            _maxPricePerSeat = maxP;
            _suggestedPricePerSeat = recommendedP;
            final current = double.tryParse(_priceController.text.trim());
            // Auto-fill with recommended price if empty or invalid
            if (current == null || current <= 0) {
              _priceController.text = recommendedP.toStringAsFixed(2);
            } else if (current > maxP) {
              // Cap at maximum if user entered value exceeds limit
              _priceController.text = maxP.toStringAsFixed(2);
            }
          });
        }
      } catch (e) {
        // Fallback to haversine distance if API call fails
        double totalDistanceKm = 0.0;

        if (_intermediateStops.isNotEmpty) {
          // Calculate haversine distances for multi-stop
          final sortedStops = List<IntermediateStop>.from(_intermediateStops)
            ..sort((a, b) => a.order.compareTo(b.order));

          // Source to first stop
          totalDistanceKm += haversineKm(
            lat1: _fromPlace!.latitude,
            lon1: _fromPlace!.longitude,
            lat2: sortedStops.first.lat,
            lon2: sortedStops.first.lng,
          );

          // Between stops
          for (int i = 0; i < sortedStops.length - 1; i++) {
            totalDistanceKm += haversineKm(
              lat1: sortedStops[i].lat,
              lon1: sortedStops[i].lng,
              lat2: sortedStops[i + 1].lat,
              lon2: sortedStops[i + 1].lng,
            );
          }

          // Last stop to destination
          totalDistanceKm += haversineKm(
            lat1: sortedStops.last.lat,
            lon1: sortedStops.last.lng,
            lat2: _toPlace!.latitude,
            lon2: _toPlace!.longitude,
          );
        } else {
          totalDistanceKm = haversineKm(
            lat1: _fromPlace!.latitude,
            lon1: _fromPlace!.longitude,
            lat2: _toPlace!.latitude,
            lon2: _toPlace!.longitude,
          );
        }

        final recommendedP = computeSuggestedPricePerSeat(
          distanceKm: totalDistanceKm,
          seats: _selectedSeats,
        );
        final maxP = computeMaxPricePerSeat(
          distanceKm: totalDistanceKm,
          seats: _selectedSeats,
        );
        if (mounted) {
          setState(() {
            _distanceKm = totalDistanceKm;
            _maxPricePerSeat = maxP;
            _suggestedPricePerSeat = recommendedP;
            final current = double.tryParse(_priceController.text.trim());
            if (current == null || current <= 0) {
              _priceController.text = recommendedP.toStringAsFixed(2);
            } else if (current > maxP) {
              _priceController.text = maxP.toStringAsFixed(2);
            }
          });
        }
      }
    }
  }

  double _calculateTotalEarnings() {
    final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    return price * _selectedSeats;
  }

  String? _getPriceErrorText() {
    final priceText = _priceController.text.trim();
    if (priceText.isEmpty) return null;
    final price = double.tryParse(priceText);
    if (price == null || price <= 0) {
      return 'Please enter a valid price';
    }
    if (_maxPricePerSeat > 0 && price > _maxPricePerSeat) {
      return 'Price exceeds maximum allowed fare of ${formatInr(_maxPricePerSeat)} per seat';
    }
    return null;
  }

  bool _validateForm() {
    if (_fromPlace == null || _toPlace == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both origin and destination'),
          backgroundColor: PostRideColors.errorRed,
        ),
      );
      return false;
    }
    // Validate date and time - ensure ride is in the future
    final now = DateTime.now();
    final selectedDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    if (selectedDateTime.isBefore(now)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select a date and time in the future. You cannot post rides for past dates/times.',
          ),
          backgroundColor: PostRideColors.errorRed,
          duration: Duration(seconds: 4),
        ),
      );
      return false;
    }

    // Additional check: Don't allow posting rides less than 1 hour in the future
    final oneHourFromNow = now.add(const Duration(hours: 1));
    if (selectedDateTime.isBefore(oneHourFromNow)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select a date and time at least 1 hour in the future to give passengers time to book.',
          ),
          backgroundColor: PostRideColors.errorRed,
          duration: Duration(seconds: 4),
        ),
      );
      return false;
    }
    if (_isRoundTrip && (_returnDate == null || _returnTime == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select return date and time for round trip'),
          backgroundColor: PostRideColors.errorRed,
        ),
      );
      return false;
    }
    if (_selectedSeats < 1 || _selectedSeats > 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select valid number of seats (1-8)'),
          backgroundColor: PostRideColors.errorRed,
        ),
      );
      return false;
    }
    final price = double.tryParse(_priceController.text.trim());
    if (price == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid price'),
          backgroundColor: PostRideColors.errorRed,
        ),
      );
      return false;
    }
    if (price > _maxPricePerSeat && _maxPricePerSeat > 0) {
      final routeInfo = _intermediateStops.isNotEmpty
          ? 'multi-stop route (${_intermediateStops.length + 1} segments, ${_distanceKm.toStringAsFixed(1)} km total)'
          : 'calculated distance of ${_distanceKm.toStringAsFixed(1)} km';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'The entered price (${formatInr(price)}) is higher than the maximum allowed fare of ${formatInr(_maxPricePerSeat)} per seat for the $routeInfo. The price cannot exceed the recommended fare derived from the total distance (${_distanceKm.toStringAsFixed(1)} km × ₹2.5). Please enter a price within the allowed limit.',
          ),
          backgroundColor: PostRideColors.errorRed,
          duration: const Duration(seconds: 5),
        ),
      );
      return false;
    }
    if (_acceptsDetours && _maxDetourKm <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please specify maximum detour distance'),
          backgroundColor: PostRideColors.errorRed,
        ),
      );
      return false;
    }
    // Check if vehicle is loaded and exists
    if (!_vehicleLoaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Loading vehicle information...'),
          backgroundColor: PostRideColors.errorRed,
        ),
      );
      return false;
    }
    if (_currentVehicle == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Please add a vehicle to your profile before posting a ride. Go to Profile > My Vehicles to add your vehicle.',
          ),
          backgroundColor: PostRideColors.errorRed,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Go to Profile',
            textColor: Colors.white,
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
            },
          ),
        ),
      );
      return false;
    }
    if (_vehicleController.text.trim().isEmpty ||
        _plateController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in vehicle model and plate number'),
          backgroundColor: PostRideColors.errorRed,
        ),
      );
      return false;
    }
    return true;
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: PostRideColors.primaryDarkGreen,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: PostRideColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (date != null) {
      setState(() => _selectedDate = date);
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _selectTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: PostRideColors.primaryDarkGreen,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: PostRideColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (time != null) {
      setState(() => _selectedTime = time);
      HapticFeedback.lightImpact();
    }
  }

  void _toggleRepeatDay(int day) {
    setState(() {
      if (_selectedRepeatDays.contains(day)) {
        _selectedRepeatDays.remove(day);
      } else {
        _selectedRepeatDays.add(day);
      }
      _selectedRepeatDays.sort();
      HapticFeedback.selectionClick();
    });
  }

  Future<void> _postRide() async {
    final currentUser = ref.read(authServiceProvider).currentUser;
    if (currentUser == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login first to post a ride.')),
        );
      }
      return;
    }

    if (_fromController.text.trim().isEmpty ||
        _toController.text.trim().isEmpty ||
        _priceController.text.trim().isEmpty ||
        _vehicleController.text.trim().isEmpty ||
        _plateController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all required fields'),
          backgroundColor: PostRideColors.errorRed,
        ),
      );
      return;
    }

    if (_fromPlace == null || _toPlace == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both locations from suggestions'),
          backgroundColor: PostRideColors.errorRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    HapticFeedback.mediumImpact();

    try {
      final authService = ref.read(authServiceProvider);
      final userData = await authService.getCurrentUserDataOnce();

      if (userData == null) {
        throw Exception('User not found');
      }

      if (userData.name.trim().isEmpty || userData.phone.trim().isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please complete your profile to continue.'),
              backgroundColor: PostRideColors.errorRed,
            ),
          );
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
        }
        return;
      }

      // Check age requirement (must be 18+)
      if (userData.dateOfBirth == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Please add your date of birth in your profile to post a ride.',
              ),
              backgroundColor: PostRideColors.errorRed,
            ),
          );
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
        }
        return;
      }

      final age = _calculateAge(userData.dateOfBirth!);
      if (age < 18) {
        if (mounted) {
          final l10n = AppLocalizations.of(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10n != null
                    ? '${l10n.ageRestrictionPost(age)}. ${l10n.currentlyAge(age)}.'
                    : 'You must be at least 18 years old to post a ride. You are currently $age years old.',
              ),
              backgroundColor: PostRideColors.errorRed,
              duration: const Duration(seconds: 4),
            ),
          );
        }
        return;
      }

      // Update vehicle in profile if it was changed
      if (_currentVehicle != null) {
        final profileService = ref.read(profileServiceProvider);
        final vehicleModelText = _vehicleController.text.trim();
        final plateText = _plateController.text.trim();
        final colorText = _vehicleColorController.text.trim();
        final seatLayoutText = _seatLayoutController.text.trim();

        // Parse brand and model from vehicle text (format: "Brand Model" or "Brand Model Year")
        String brand = '';
        String model = '';
        if (vehicleModelText.isNotEmpty) {
          final parts = vehicleModelText.split(' ');
          if (parts.length >= 2) {
            brand = parts[0];
            model = parts.sublist(1).join(' ');
          } else {
            brand = vehicleModelText;
            model = '';
          }
        }

        // Check if vehicle info has changed
        bool hasChanged = false;
        if (_currentVehicle!.brand != brand ||
            _currentVehicle!.model != model ||
            _currentVehicle!.registrationNumber != plateText ||
            _currentVehicle!.color != colorText ||
            (_currentVehicle!.seatingLayout ?? '') != seatLayoutText) {
          hasChanged = true;
        }

        // Update vehicle in profile if changed
        if (hasChanged) {
          try {
            await profileService.updateVehicle(
              vehicleId: _currentVehicle!.id,
              brand: brand.isNotEmpty ? brand : _currentVehicle!.brand,
              model: model.isNotEmpty ? model : _currentVehicle!.model,
              registrationNumber: plateText.isNotEmpty
                  ? plateText
                  : _currentVehicle!.registrationNumber,
              color: colorText.isNotEmpty ? colorText : _currentVehicle!.color,
              seatingLayout: seatLayoutText.isNotEmpty
                  ? seatLayoutText
                  : _currentVehicle!.seatingLayout,
            );
            // Reload vehicle to get updated data
            await _loadVehicleFromProfile();
          } catch (e) {
            // Log error but continue with ride posting
            debugPrint('Error updating vehicle: $e');
          }
        }
      }

      final directions = await DirectionsService().fetchRoute(
        fromLat: _fromPlace!.latitude,
        fromLng: _fromPlace!.longitude,
        toLat: _toPlace!.latitude,
        toLng: _toPlace!.longitude,
      );

      // Check for overlapping rides
      final rideService = ref.read(rideServiceProvider);
      final tempRide = RideModel(
        id: '',
        driverId: userData.id,
        driverName: userData.name,
        driverPhoto: userData.photoUrl,
        driverRating: userData.rating,
        departureCity: _fromController.text.trim(),
        destinationCity: _toController.text.trim(),
        date: _selectedDate,
        time: _selectedTime.format(context),
        availableSeats: _selectedSeats,
        pricePerSeat: double.parse(_priceController.text),
        recommendedPricePerSeat: _suggestedPricePerSeat,
        vehicleModel: _vehicleController.text.trim(),
        numberPlate: _plateController.text.trim(),
        hasAC: _hasAC,
        petFriendly: _petFriendly,
        ambience: _ambience,
        hasWiFi: _hasWiFi,
        hasPhoneCharging: _hasPhoneCharging,
        hasLuggageSpace: _hasLuggageSpace,
        isRepeat: _isRepeat,
        repeatDays: _selectedRepeatDays,
        paymentMethod: _paymentMethod,
        invitedFriendIds: _invitedFriendIds,
        departureAddress:
            _fromPlace?.fullAddress ?? _fromController.text.trim(),
        departureLat: _fromPlace?.latitude ?? 0.0,
        departureLng: _fromPlace?.longitude ?? 0.0,
        departurePlaceId: _fromPlace?.placeId ?? '',
        destinationAddress: _toPlace?.fullAddress ?? _toController.text.trim(),
        destinationLat: _toPlace?.latitude ?? 0.0,
        destinationLng: _toPlace?.longitude ?? 0.0,
        destinationPlaceId: _toPlace?.placeId ?? '',
        routePolyline: _selectedRoute?.polyline ?? directions.polyline,
        routeDistanceKm: _selectedRoute?.distanceKm ?? directions.distanceKm,
        selectedRouteIndex: _selectedRoute?.routeIndex,
        selectedRouteSummary: _selectedRoute?.summary,
        cityOfferings: _cityOfferings,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        // Extended fields
        isRoundTrip: _isRoundTrip,
        returnDate: _returnDate,
        returnTime: _returnTime?.format(context),
        isPriceNegotiable: _isPriceNegotiable,
        currency: _currency,
        allowsSmallBag: _allowsSmallBag,
        allowsMediumBag: _allowsMediumBag,
        allowsLargeLuggage: _allowsLargeLuggage,
        allowsNoLuggage: _allowsNoLuggage,
        acceptsDetours: _acceptsDetours,
        maxDetourKm: _maxDetourKm,
        detourAffectsPricing: _detourAffectsPricing,
        vehicleColor: _vehicleColorController.text.trim(),
        vehicleSeatLayout: _seatLayoutController.text.trim(),
        vehicleId: _selectedVehicleId,
        smokingAllowed: _smokingAllowed,
        womenOnly: _womenOnly,
        musicPreference: _musicPreference,
        intermediateStops: _intermediateStops,
        customNotes: _customNotesController.text.trim(),
        cancellationPolicy: _cancellationPolicy,
        isDraft: false,
      );

      final overlapping = await rideService.checkOverlappingRides(
        driverId: userData.id,
        departureDate: _selectedDate,
        departureTime: _selectedTime,
        returnDate: _returnDate,
        returnTime: _returnTime,
        excludeRideId: null,
      );
      if (overlapping.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'You have ${overlapping.length} overlapping ride(s). Please adjust your schedule.',
              ),
              backgroundColor: PostRideColors.errorRed,
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      final ride = tempRide;

      await rideService.createRide(ride);

      if (mounted) {
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Ride posted successfully!'),
            backgroundColor: PostRideColors.successGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        // Navigate to bookings screen
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) =>
                const BookingsScreen(initialTab: BookingsInitialTab.driver),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to post ride: ${e.toString()}'),
            backgroundColor: PostRideColors.errorRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _navigateToScreen(Widget screen) {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(1.0, 0.0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeInOut),
                ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: AppColors.backgroundLight,
            appBar: AppBar(
              backgroundColor: AppColors.cardWhite,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back,
                  color: AppColors.textPrimary,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: Text(
                'Post a Ride',
                style: AppTypography.titleLarge.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              centerTitle: true,
            ),
            body: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Route Details Section
                          _buildRouteDetailsSection(),
                          const SizedBox(height: AppSpacing.lg),

                          // Booking Permissions Section (only shown when there are intermediate stops)
                          if (_intermediateStops.isNotEmpty) ...[
                            _buildBookingPermissionsCard(),
                            const SizedBox(height: AppSpacing.lg),
                          ],

                          // When? Section
                          _buildWhenSection(),
                          const SizedBox(height: AppSpacing.lg),

                          // Seats & Price Section
                          _buildSeatsPriceSection(),
                          const SizedBox(height: AppSpacing.lg),

                          // Vehicle Section
                          _buildVehicleSection(),
                          const SizedBox(height: AppSpacing.lg),

                          // Additional Details Section
                          _buildAdditionalDetailsSection(),
                          const SizedBox(height: AppSpacing.lg),

                          // Preferences Section
                          _buildPreferencesSection(),
                          const SizedBox(height: AppSpacing.lg),

                          // Repeat Schedule Section
                          _buildRepeatScheduleSection(),
                          const SizedBox(height: AppSpacing.xl),
                        ],
                      ),
                    ),
                  ),
                ),

                // Footer with Estimated Earnings and Publish Button
                _buildFooter(),
              ],
            ),
          ),
          authState.when(
            data: (user) {
              if (user == null) {
                return LoginBlockerOverlay(
                  action: 'post a ride',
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
            loading: () {
              final authService = ref.read(authServiceProvider);
              final currentUser = authService.currentUser;
              if (currentUser == null) {
                return const SizedBox.shrink();
              }
              return const SizedBox.shrink();
            },
            error: (err, stack) => LoginBlockerOverlay(
              action: 'post a ride',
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
      ),
    );
  }

  // Round trip toggle card
  Widget _buildRoundTripToggle() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PostRideColors.whiteCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PostRideColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Checkbox(
            value: _isRoundTrip,
            activeColor: PostRideColors.primaryDarkGreen,
            onChanged: (value) {
              setState(() => _isRoundTrip = value ?? false);
              if (!_isRoundTrip) {
                _returnDate = null;
                _returnTime = null;
              }
              HapticFeedback.selectionClick();
            },
          ),
          const Expanded(
            child: Text(
              'Round trip',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: PostRideColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Price negotiable card
  Widget _buildPriceNegotiableCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PostRideColors.whiteCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PostRideColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Checkbox(
            value: _isPriceNegotiable,
            activeColor: PostRideColors.primaryDarkGreen,
            onChanged: (value) {
              setState(() => _isPriceNegotiable = value ?? false);
              HapticFeedback.selectionClick();
            },
          ),
          const Expanded(
            child: Text(
              'Price is negotiable',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: PostRideColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Luggage & Detours card
  Widget _buildLuggageDetoursCard() {
    return Column(
      children: [
        // Luggage allowances
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: PostRideColors.whiteCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: PostRideColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Luggage Allowed',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: PostRideColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              _buildCheckboxOption(
                'Small bag',
                _allowsSmallBag,
                (v) => setState(() => _allowsSmallBag = v),
              ),
              _buildCheckboxOption(
                'Medium bag',
                _allowsMediumBag,
                (v) => setState(() => _allowsMediumBag = v),
              ),
              _buildCheckboxOption(
                'Large luggage',
                _allowsLargeLuggage,
                (v) => setState(() => _allowsLargeLuggage = v),
              ),
              _buildCheckboxOption(
                'No luggage',
                _allowsNoLuggage,
                (v) => setState(() => _allowsNoLuggage = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Detours
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: PostRideColors.whiteCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: PostRideColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Checkbox(
                    value: _acceptsDetours,
                    activeColor: PostRideColors.primaryDarkGreen,
                    onChanged: (value) {
                      setState(() => _acceptsDetours = value ?? false);
                      HapticFeedback.selectionClick();
                    },
                  ),
                  const Expanded(
                    child: Text(
                      'Accept detours',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: PostRideColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              if (_acceptsDetours) ...[
                const SizedBox(height: 16),
                Text(
                  'Maximum detour: ${_maxDetourKm.toStringAsFixed(1)} km',
                  style: TextStyle(
                    fontSize: 14,
                    color: PostRideColors.textSecondary,
                  ),
                ),
                Slider(
                  value: _maxDetourKm,
                  min: 0,
                  max: 50,
                  divisions: 50,
                  activeColor: PostRideColors.primaryDarkGreen,
                  onChanged: (value) {
                    setState(() => _maxDetourKm = value);
                    HapticFeedback.selectionClick();
                  },
                ),
                Row(
                  children: [
                    Checkbox(
                      value: _detourAffectsPricing,
                      activeColor: PostRideColors.primaryDarkGreen,
                      onChanged: (value) {
                        setState(() => _detourAffectsPricing = value ?? false);
                        HapticFeedback.selectionClick();
                      },
                    ),
                    const Expanded(
                      child: Text(
                        'Detour affects pricing',
                        style: TextStyle(
                          fontSize: 14,
                          color: PostRideColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // Extended Vehicle card
  Widget _buildExtendedVehicleCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PostRideColors.whiteCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PostRideColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          TextFormField(
            controller: _vehicleColorController,
            decoration: InputDecoration(
              labelText: 'Vehicle Color',
              prefixIcon: const Icon(Icons.color_lens),
              filled: true,
              fillColor: PostRideColors.mintGlowBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: PostRideColors.cardBorder),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _seatLayoutController,
            decoration: InputDecoration(
              labelText: 'Seat Layout (e.g., 2+2, 2+3)',
              prefixIcon: const Icon(Icons.event_seat),
              filled: true,
              fillColor: PostRideColors.mintGlowBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: PostRideColors.cardBorder),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Preferences card
  Widget _buildPreferencesCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PostRideColors.whiteCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PostRideColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildCheckboxOption(
            'Smoking allowed',
            _smokingAllowed,
            (v) => setState(() => _smokingAllowed = v),
          ),
          _buildCheckboxOption(
            'Pet friendly',
            _petFriendly,
            (v) => setState(() => _petFriendly = v),
          ),
          _buildCheckboxOption(
            'AC available',
            _hasAC,
            (v) => setState(() => _hasAC = v),
          ),
          _buildCheckboxOption(
            'WiFi',
            _hasWiFi,
            (v) => setState(() => _hasWiFi = v),
          ),
          _buildCheckboxOption(
            'Phone Charging',
            _hasPhoneCharging,
            (v) => setState(() => _hasPhoneCharging = v),
          ),
          _buildCheckboxOption(
            'Luggage Space',
            _hasLuggageSpace,
            (v) => setState(() => _hasLuggageSpace = v),
          ),
          const SizedBox(height: 16),
          const Text(
            'Music Preference',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: PostRideColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _buildMusicOption('Music', 'music')),
              const SizedBox(width: 8),
              Expanded(child: _buildMusicOption('Silent', 'silent')),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMusicOption('Conversation', 'conversation'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Stops card
  Future<void> _addIntermediateStop(PlaceSuggestion place) async {
    final sortedStops = List<IntermediateStop>.from(_intermediateStops)
      ..sort((a, b) => a.order.compareTo(b.order));
    final nextOrder = sortedStops.isEmpty ? 1 : sortedStops.last.order + 1;

    final newStop = IntermediateStop(
      address: place.fullAddress,
      lat: place.latitude,
      lng: place.longitude,
      placeId: place.placeId,
      order: nextOrder,
    );

    setState(() {
      _intermediateStops.add(newStop);
    });

    await _recalculatePricing();
  }

  Future<void> _removeIntermediateStop(IntermediateStop stop) async {
    setState(() {
      _intermediateStops.remove(stop);
      // Reorder remaining stops
      final sortedStops = List<IntermediateStop>.from(_intermediateStops)
        ..sort((a, b) => a.order.compareTo(b.order));
      for (int i = 0; i < sortedStops.length; i++) {
        final index = _intermediateStops.indexOf(sortedStops[i]);
        _intermediateStops[index] = sortedStops[i].copyWith(order: i + 1);
      }
    });
    HapticFeedback.selectionClick();
    await _recalculatePricing();
  }

  Future<void> _reorderStop(IntermediateStop stop, bool moveUp) async {
    final sortedStops = List<IntermediateStop>.from(_intermediateStops)
      ..sort((a, b) => a.order.compareTo(b.order));
    final currentIndex = sortedStops.indexWhere((s) => s.order == stop.order);

    if (moveUp && currentIndex > 0) {
      // Swap with previous
      final prevStop = sortedStops[currentIndex - 1];
      setState(() {
        final prevIndex = _intermediateStops.indexOf(prevStop);
        final currentIdx = _intermediateStops.indexOf(stop);
        _intermediateStops[prevIndex] = prevStop.copyWith(order: stop.order);
        _intermediateStops[currentIdx] = stop.copyWith(order: prevStop.order);
      });
      HapticFeedback.selectionClick();
      await _recalculatePricing();
    } else if (!moveUp && currentIndex < sortedStops.length - 1) {
      // Swap with next
      final nextStop = sortedStops[currentIndex + 1];
      setState(() {
        final nextIndex = _intermediateStops.indexOf(nextStop);
        final currentIdx = _intermediateStops.indexOf(stop);
        _intermediateStops[nextIndex] = nextStop.copyWith(order: stop.order);
        _intermediateStops[currentIdx] = stop.copyWith(order: nextStop.order);
      });
      HapticFeedback.selectionClick();
      await _recalculatePricing();
    }
  }

  Widget _buildStopsCard() {
    final sortedStops = List<IntermediateStop>.from(_intermediateStops)
      ..sort((a, b) => a.order.compareTo(b.order));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PostRideColors.whiteCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PostRideColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Intermediate Stops (Optional)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: PostRideColors.textPrimary,
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  // Show location picker to add stop
                  // For now, we'll use a simple approach - in production, use a proper location picker
                  // This is a placeholder - you'll need to implement location selection UI
                  final result = await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => Scaffold(
                        appBar: AppBar(
                          title: const Text('Add Stop'),
                          backgroundColor: PostRideColors.primaryDarkGreen,
                        ),
                        body: LocationSearchField(
                          controller: TextEditingController(),
                          hintText: 'Search for a location',
                          icon: Icons.search,
                          onSelected: (place) {
                            Navigator.pop(context, place);
                          },
                        ),
                      ),
                    ),
                  );
                  if (result != null && result is PlaceSuggestion) {
                    await _addIntermediateStop(result);
                  }
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Stop'),
                style: TextButton.styleFrom(
                  foregroundColor: PostRideColors.primaryDarkGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (sortedStops.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: PostRideColors.mintGlowBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: PostRideColors.cardBorder),
              ),
              child: Center(
                child: Text(
                  'No stops added. Tap "Add Stop" to add intermediate locations.',
                  style: TextStyle(
                    fontSize: 14,
                    color: PostRideColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            ...sortedStops.asMap().entries.map((entry) {
              final index = entry.key;
              final stop = entry.value;
              final isFirst = index == 0;
              final isLast = index == sortedStops.length - 1;
              final segmentLabel = isFirst
                  ? 'From source'
                  : 'From stop ${stop.order - 1}';

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: PostRideColors.mintGlowBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: PostRideColors.cardBorder.withOpacity(0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: PostRideColors.primaryDarkGreen,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${stop.order}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                stop.address,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: PostRideColors.textPrimary,
                                ),
                              ),
                              if (stop.segmentDistanceKm > 0)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        segmentLabel,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: PostRideColors.textSecondary,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.straighten,
                                            size: 14,
                                            color: PostRideColors.textSecondary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${stop.segmentDistanceKm.toStringAsFixed(1)} km',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color:
                                                  PostRideColors.textSecondary,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Icon(
                                            Icons.currency_rupee,
                                            size: 14,
                                            color:
                                                PostRideColors.primaryDarkGreen,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${stop.segmentPricePerSeat.toStringAsFixed(2)}/seat',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: PostRideColors
                                                  .primaryDarkGreen,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // Reorder buttons
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                Icons.arrow_upward,
                                size: 16,
                                color: isFirst
                                    ? Colors.grey
                                    : PostRideColors.primaryDarkGreen,
                              ),
                              onPressed: isFirst
                                  ? null
                                  : () => _reorderStop(stop, true),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.arrow_downward,
                                size: 16,
                                color: isLast
                                    ? Colors.grey
                                    : PostRideColors.primaryDarkGreen,
                              ),
                              onPressed: isLast
                                  ? null
                                  : () => _reorderStop(stop, false),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          color: PostRideColors.errorRed,
                          onPressed: () => _removeIntermediateStop(stop),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          // Show final segment to destination if there are stops
          if (sortedStops.isNotEmpty &&
              _toPlace != null &&
              _finalSegmentDistanceKm > 0)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: PostRideColors.mintGlowBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: PostRideColors.cardBorder.withOpacity(0.5),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.location_on,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _toPlace?.fullAddress ?? 'Destination',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: PostRideColors.textPrimary,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'From stop ${sortedStops.length}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: PostRideColors.textSecondary,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Icon(
                                    Icons.straighten,
                                    size: 14,
                                    color: PostRideColors.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${_finalSegmentDistanceKm.toStringAsFixed(1)} km',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: PostRideColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Icon(
                                    Icons.currency_rupee,
                                    size: 14,
                                    color: PostRideColors.primaryDarkGreen,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${_finalSegmentPricePerSeat.toStringAsFixed(2)}/seat',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: PostRideColors.primaryDarkGreen,
                                    ),
                                  ),
                                ],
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
        ],
      ),
    );
  }

  // Booking Permissions Card
  Widget _buildBookingPermissionsCard() {
    final sortedStops = List<IntermediateStop>.from(_intermediateStops)
      ..sort((a, b) => a.order.compareTo(b.order));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PostRideColors.whiteCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PostRideColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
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
                Icons.people_outline,
                size: 20,
                color: PostRideColors.primaryDarkGreen,
              ),
              const SizedBox(width: 8),
              const Text(
                'Booking Permissions',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: PostRideColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Choose which stops passengers can book from or to',
            style: TextStyle(fontSize: 13, color: PostRideColors.textSecondary),
          ),
          const SizedBox(height: 20),
          // Source (always enabled)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
            decoration: BoxDecoration(
              color: PostRideColors.mintGlowBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: PostRideColors.cardBorder.withOpacity(0.5),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: PostRideColors.primaryDarkGreen,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.location_on,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _fromPlace?.fullAddress ?? 'Source',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: PostRideColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Source (Always enabled)',
                        style: TextStyle(
                          fontSize: 11,
                          color: PostRideColors.textSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: true,
                  onChanged: null, // Disabled - source is always enabled
                  activeColor: PostRideColors.primaryDarkGreen,
                ),
              ],
            ),
          ),
          // Intermediate stops with toggles
          ...sortedStops.asMap().entries.map((entry) {
            final index = entry.key;
            final stop = entry.value;
            return Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              decoration: BoxDecoration(
                color: PostRideColors.mintGlowBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: PostRideColors.cardBorder.withOpacity(0.5),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: PostRideColors.primaryDarkGreen,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${stop.order}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stop.address,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: PostRideColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Stop ${stop.order}',
                          style: TextStyle(
                            fontSize: 11,
                            color: PostRideColors.textSecondary,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: stop.bookingAllowed,
                    onChanged: (value) {
                      setState(() {
                        final stopIndex = _intermediateStops.indexOf(stop);
                        if (stopIndex != -1) {
                          _intermediateStops[stopIndex] = stop.copyWith(
                            bookingAllowed: value,
                          );
                        }
                      });
                      HapticFeedback.selectionClick();
                    },
                    activeColor: PostRideColors.primaryDarkGreen,
                  ),
                ],
              ),
            );
          }),
          // Destination (always enabled)
          if (_toPlace != null)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              decoration: BoxDecoration(
                color: PostRideColors.mintGlowBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: PostRideColors.cardBorder.withOpacity(0.5),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.location_on,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _toPlace!.fullAddress,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: PostRideColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Destination (Always enabled)',
                          style: TextStyle(
                            fontSize: 11,
                            color: PostRideColors.textSecondary,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: true,
                    onChanged: null, // Disabled - destination is always enabled
                    activeColor: PostRideColors.primaryDarkGreen,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // Notes & Policy card
  Widget _buildNotesPolicyCard() {
    return Column(
      children: [
        // Custom notes
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: PostRideColors.whiteCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: PostRideColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Custom Notes for Passengers',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: PostRideColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _customNotesController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Meeting instructions, rules, road conditions...',
                  filled: true,
                  fillColor: PostRideColors.mintGlowBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: PostRideColors.cardBorder,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Cancellation policy
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: PostRideColors.whiteCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: PostRideColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cancellation Policy',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: PostRideColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildPolicyOption('Flexible', 'flexible')),
                  const SizedBox(width: 8),
                  Expanded(child: _buildPolicyOption('Moderate', 'moderate')),
                  const SizedBox(width: 8),
                  Expanded(child: _buildPolicyOption('Strict', 'strict')),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Helper methods for single page form
  Widget _buildCheckboxOption(
    String label,
    bool value,
    Function(bool) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Checkbox(
            value: value,
            activeColor: PostRideColors.primaryDarkGreen,
            onChanged: (v) {
              onChanged(v ?? false);
              HapticFeedback.selectionClick();
            },
          ),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: PostRideColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMusicOption(String label, String value) {
    final isSelected = _musicPreference == value;
    return GestureDetector(
      onTap: () {
        setState(() => _musicPreference = value);
        HapticFeedback.selectionClick();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? PostRideColors.primaryDarkGreen
              : PostRideColors.dayButtonUnselected,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected ? Colors.white : PostRideColors.textPrimary,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildPolicyOption(String label, String value) {
    final isSelected = _cancellationPolicy == value;
    return GestureDetector(
      onTap: () {
        setState(() => _cancellationPolicy = value);
        HapticFeedback.selectionClick();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? PostRideColors.primaryDarkGreen
              : PostRideColors.dayButtonUnselected,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected ? Colors.white : PostRideColors.textPrimary,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  // Location Card with vertical connecting line
  Widget _buildLocationCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PostRideColors.whiteCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PostRideColors.cardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Vertical connecting line
          Positioned(
            left: 20,
            top: 30,
            bottom: 30,
            child: CustomPaint(
              size: const Size(2, double.infinity),
              painter: DottedLinePainter(color: PostRideColors.dividerLine),
            ),
          ),
          // Location fields
          Column(
            children: [
              _CustomLocationInput(
                controller: _fromController,
                hintText: 'Seaview Avenue',
                icon: Icons.location_on,
                isFilled: true,
                onSelected: (p) async {
                  setState(() {
                    _fromPlace = p;
                  });
                  await _recalculatePricing();
                },
              ),
              Container(
                height: 1,
                margin: const EdgeInsets.symmetric(vertical: 8),
                color: PostRideColors.dividerLine,
              ),
              _CustomLocationInput(
                controller: _toController,
                hintText: 'Brighton Airport',
                icon: Icons.location_on_outlined,
                isFilled: false,
                showPlusIcon: true,
                onSelected: (p) async {
                  setState(() {
                    _toPlace = p;
                  });
                  await _recalculatePricing();
                },
              ),
              // Find Routes Button (shown when both locations are selected)
              if (_fromPlace != null && _toPlace != null) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _navigateToRouteSelection,
                    icon: const Icon(Icons.route, color: Colors.white),
                    label: const Text(
                      'Find Routes',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PostRideColors.primaryDarkGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  void _navigateToRouteSelection() {
    if (_fromPlace == null || _toPlace == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both starting point and destination'),
        ),
      );
      return;
    }

    // Build waypoints list from intermediate stops
    List<({double lat, double lng})>? waypoints;
    if (_intermediateStops.isNotEmpty) {
      waypoints = _intermediateStops
          .map((stop) => (lat: stop.lat, lng: stop.lng))
          .toList();
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => RouteSelectionScreen(
          fromLat: _fromPlace!.latitude,
          fromLng: _fromPlace!.longitude,
          toLat: _toPlace!.latitude,
          toLng: _toPlace!.longitude,
          fromAddress: _fromPlace!.fullAddress,
          toAddress: _toPlace!.fullAddress,
          waypoints: waypoints,
        ),
      ),
    );
  }

  Widget _buildReturnCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PostRideColors.whiteCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PostRideColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Return',
            style: TextStyle(
              fontSize: 12,
              color: PostRideColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildDateTile(
                  date: _returnDate ?? DateTime.now(),
                  onDateSelected: (date) => setState(() => _returnDate = date),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTimeTile(
                  time: _returnTime ?? TimeOfDay.now(),
                  onTimeSelected: (time) => setState(() => _returnTime = time),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateTile({DateTime? date, Function(DateTime)? onDateSelected}) {
    final displayDate = date ?? _selectedDate;
    final onTap = onDateSelected != null
        ? () async {
            final selected = await showDatePicker(
              context: context,
              initialDate: displayDate,
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 365)),
            );
            if (selected != null) onDateSelected(selected);
          }
        : _selectDate;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: PostRideColors.mintGlowBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: PostRideColors.cardBorder),
          ),
          child: Row(
            children: [
              Icon(
                Icons.calendar_today,
                size: 18,
                color: PostRideColors.textSecondary,
              ),
              const SizedBox(width: 12),
              Text(
                DateFormat('EEE, dd MMM').format(displayDate),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: PostRideColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimeTile({
    TimeOfDay? time,
    Function(TimeOfDay)? onTimeSelected,
  }) {
    final displayTime = time ?? _selectedTime;
    final onTap = onTimeSelected != null
        ? () async {
            final selected = await showTimePicker(
              context: context,
              initialTime: displayTime,
            );
            if (selected != null) onTimeSelected(selected);
          }
        : _selectTime;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: PostRideColors.mintGlowBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: PostRideColors.cardBorder),
          ),
          child: Row(
            children: [
              Icon(
                Icons.access_time,
                size: 18,
                color: PostRideColors.textSecondary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  displayTime.format(context),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: PostRideColors.textPrimary,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_drop_down,
                color: PostRideColors.inactiveIconGrey,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 2. Departure Card
  Widget _buildDepartureCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PostRideColors.whiteCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PostRideColors.cardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Departure',
            style: TextStyle(
              fontSize: 12,
              color: PostRideColors.textSecondary,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildDateTile()),
              const SizedBox(width: 12),
              Expanded(child: _buildTimeTile()),
            ],
          ),
        ],
      ),
    );
  }

  // 3. Seats Available Slider
  Widget _buildSeatsSlider() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Seats Available',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: PostRideColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 20),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: PostRideColors.primaryDarkGreen,
            inactiveTrackColor: PostRideColors.inactiveSliderGrey,
            thumbColor: PostRideColors.primaryDarkGreen,
            overlayColor: PostRideColors.primaryDarkGreen.withOpacity(0.1),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
            trackHeight: 4,
          ),
          child: Slider(
            value: _selectedSeats.toDouble(),
            min: 1,
            max: 4,
            divisions: 3,
            onChanged: (value) {
              setState(() => _selectedSeats = value.toInt());
              HapticFeedback.selectionClick();
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(4, (index) {
            final seatCount = index + 1;
            final isSelected = _selectedSeats == seatCount;
            return GestureDetector(
              onTap: () {
                setState(() => _selectedSeats = seatCount);
                HapticFeedback.selectionClick();
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected
                      ? PostRideColors.primaryDarkGreen
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$seatCount',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : PostRideColors.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  // 4. Price + Car Info Card
  Widget _buildPriceCarCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PostRideColors.whiteCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PostRideColors.cardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Price per mile
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Price/mile',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: PostRideColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: PostRideColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: '4.00',
                          hintStyle: TextStyle(
                            color: PostRideColors.textSecondary.withOpacity(
                              0.5,
                            ),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: PostRideColors.mintGlowBackground,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: PostRideColors.mintGlowBackground,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: PostRideColors.cardBorder,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('🇺🇸', style: TextStyle(fontSize: 16)),
                            const SizedBox(width: 6),
                            DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _currency,
                                isExpanded: false,
                                icon: Icon(
                                  Icons.arrow_drop_down,
                                  color: PostRideColors.textSecondary,
                                  size: 20,
                                ),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: PostRideColors.textPrimary,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'INR',
                                    child: Text('INR'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'USD',
                                    child: Text('USD'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'EUR',
                                    child: Text('EUR'),
                                  ),
                                ],
                                onChanged: (value) {
                                  setState(() => _currency = value!);
                                  HapticFeedback.selectionClick();
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Car Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Car Details',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: PostRideColors.textPrimary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text(
                              'Edit car details feature coming soon!',
                            ),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        );
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 12,
                              color: PostRideColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.edit,
                            size: 14,
                            color: PostRideColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: PostRideColors.mintGlowBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: PostRideColors.cardBorder,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: PostRideColors.whiteCard,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.directions_car,
                          size: 20,
                          color: PostRideColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!_vehicleLoaded)
                              Text(
                                'Loading vehicle...',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: PostRideColors.textSecondary,
                                  fontStyle: FontStyle.italic,
                                ),
                              )
                            else if (_currentVehicle == null)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'No vehicle added',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: PostRideColors.errorRed,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Add a vehicle in Profile > My Vehicles',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: PostRideColors.textSecondary,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              )
                            else
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _vehicleController.text.isEmpty
                                        ? '${_currentVehicle!.brand} ${_currentVehicle!.model}'
                                        : _vehicleController.text,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: PostRideColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _plateController.text.isEmpty
                                        ? _currentVehicle!.registrationNumber
                                        : _plateController.text,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: PostRideColors.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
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
        ],
      ),
    );
  }

  // 5. Repeat Ride Section
  Widget _buildRepeatSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Theme(
              data: Theme.of(context).copyWith(
                unselectedWidgetColor: PostRideColors.inactiveIconGrey,
              ),
              child: Checkbox(
                value: _isRepeat,
                activeColor: PostRideColors.primaryDarkGreen,
                checkColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                onChanged: (value) {
                  setState(() => _isRepeat = value ?? false);
                  HapticFeedback.selectionClick();
                },
              ),
            ),
            const Text(
              'Repeat',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: PostRideColors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        if (_isRepeat) ...[
          const SizedBox(height: 12),
          Row(
            children: List.generate(7, (index) {
              final dayIndex = index + 1; // 1=Monday, 7=Sunday
              final dayNames = [
                'Mon',
                'Tue',
                'Wed',
                'Thu',
                'Fri',
                'Sat',
                'Sun',
              ];
              final isSelected = _selectedRepeatDays.contains(dayIndex);
              return Expanded(
                child: GestureDetector(
                  onTap: () => _toggleRepeatDay(dayIndex),
                  child: Container(
                    margin: EdgeInsets.only(right: index < 6 ? 6 : 0),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? PostRideColors.primaryDarkGreen
                          : PostRideColors.dayButtonUnselected,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      dayNames[index],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : PostRideColors.textPrimary,
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  // 6. Payment Method Card
  Widget _buildPaymentMethodCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PostRideColors.whiteCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PostRideColors.cardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Preferred Payment Method',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: PostRideColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildPaymentButton(
                  label: 'Cash',
                  icon: Icons.money,
                  isSelected: _paymentMethod == 'cash',
                  onTap: () {
                    setState(() => _paymentMethod = 'cash');
                    HapticFeedback.selectionClick();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildPaymentButton(
                  label: 'Cards',
                  icon: Icons.credit_card,
                  isSelected: _paymentMethod == 'cards',
                  onTap: () {
                    setState(() => _paymentMethod = 'cards');
                    HapticFeedback.selectionClick();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildPaymentButton(
                  label: 'Paypal',
                  icon: Icons.payment,
                  isSelected: _paymentMethod == 'paypal',
                  onTap: () {
                    setState(() => _paymentMethod = 'paypal');
                    HapticFeedback.selectionClick();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected
                ? PostRideColors.primaryDarkGreen
                : PostRideColors.dayButtonUnselected,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected
                    ? Colors.white
                    : (label == 'Paypal'
                          ? const Color(0xFF0070BA)
                          : PostRideColors.textSecondary),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : PostRideColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 7. Invite Friends
  Widget _buildInviteFriends() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Invite Friends',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: PostRideColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            // Two profile pictures
            ...List.generate(2, (index) {
              return Container(
                margin: const EdgeInsets.only(right: 12),
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: PostRideColors.dayButtonUnselected,
                  shape: BoxShape.circle,
                  border: Border.all(color: PostRideColors.whiteCard, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.person,
                  color: PostRideColors.textSecondary,
                  size: 28,
                ),
              );
            }),
            // Two add buttons
            ...List.generate(2, (index) {
              return GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Invite friends feature coming soon!',
                      ),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 12),
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: PostRideColors.dayButtonUnselected,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: PostRideColors.cardBorder,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.add,
                    color: PostRideColors.textSecondary,
                    size: 24,
                  ),
                ),
              );
            }),
          ],
        ),
      ],
    );
  }

  // Draft saving
  Future<void> _saveDraft() async {
    final currentUser = ref.read(authServiceProvider).currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to save drafts')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final authService = ref.read(authServiceProvider);
      final userData = await authService.getCurrentUserDataOnce();
      if (userData == null) throw Exception('User not found');

      final ride = RideModel(
        id: _draftId ?? '',
        driverId: userData.id,
        driverName: userData.name,
        driverPhoto: userData.photoUrl,
        driverRating: userData.rating,
        departureCity: _fromController.text.trim(),
        destinationCity: _toController.text.trim(),
        date: _selectedDate,
        time: _selectedTime.format(context),
        availableSeats: _selectedSeats,
        pricePerSeat: double.tryParse(_priceController.text.trim()) ?? 0.0,
        recommendedPricePerSeat: _suggestedPricePerSeat,
        vehicleModel: _vehicleController.text.trim(),
        numberPlate: _plateController.text.trim(),
        hasAC: _hasAC,
        petFriendly: _petFriendly,
        ambience: _ambience,
        hasWiFi: _hasWiFi,
        hasPhoneCharging: _hasPhoneCharging,
        hasLuggageSpace: _hasLuggageSpace,
        isRepeat: _isRepeat,
        repeatDays: _selectedRepeatDays,
        paymentMethod: _paymentMethod,
        invitedFriendIds: _invitedFriendIds,
        departureAddress:
            _fromPlace?.fullAddress ?? _fromController.text.trim(),
        departureLat: _fromPlace?.latitude ?? 0.0,
        departureLng: _fromPlace?.longitude ?? 0.0,
        departurePlaceId: _fromPlace?.placeId ?? '',
        destinationAddress: _toPlace?.fullAddress ?? _toController.text.trim(),
        destinationLat: _toPlace?.latitude ?? 0.0,
        destinationLng: _toPlace?.longitude ?? 0.0,
        destinationPlaceId: _toPlace?.placeId ?? '',
        routePolyline: _routePolyline ?? '',
        routeDistanceKm: _distanceKm,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        isRoundTrip: _isRoundTrip,
        returnDate: _returnDate,
        returnTime: _returnTime?.format(context),
        isPriceNegotiable: _isPriceNegotiable,
        currency: _currency,
        allowsSmallBag: _allowsSmallBag,
        allowsMediumBag: _allowsMediumBag,
        allowsLargeLuggage: _allowsLargeLuggage,
        allowsNoLuggage: _allowsNoLuggage,
        acceptsDetours: _acceptsDetours,
        maxDetourKm: _maxDetourKm,
        detourAffectsPricing: _detourAffectsPricing,
        vehicleColor: _vehicleColorController.text.trim(),
        vehicleSeatLayout: _seatLayoutController.text.trim(),
        vehicleId: _selectedVehicleId,
        smokingAllowed: _smokingAllowed,
        womenOnly: _womenOnly,
        musicPreference: _musicPreference,
        intermediateStops: _intermediateStops,
        customNotes: _customNotesController.text.trim(),
        cancellationPolicy: _cancellationPolicy,
        isDraft: true,
      );

      final rideService = ref.read(rideServiceProvider);
      final draftId = await rideService.saveDraft(ride);
      setState(() => _draftId = draftId);

      if (mounted) {
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Draft saved successfully!'),
            backgroundColor: PostRideColors.successGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save draft: ${e.toString()}'),
            backgroundColor: PostRideColors.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Publish ride (updated with all fields)
  Future<void> _publishRide() async {
    if (!_validateForm()) return;
    await _postRide();
  }

  // Post Ride Button
  Widget _buildPostRideButton() {
    return Column(
      children: [
        // Save Draft button
        TextButton(
          onPressed: _isLoading ? null : _saveDraft,
          child: const Text('Save Draft'),
        ),
        const SizedBox(height: 8),
        // Post Ride button
        Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: PostRideColors.primaryDarkGreen.withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ElevatedButton(
            onPressed: _isLoading ? null : _publishRide,
            style: ElevatedButton.styleFrom(
              backgroundColor: PostRideColors.primaryDarkGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'Post Ride',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  // Route Details Section
  Widget _buildRouteDetailsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Route Details',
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
            children: [
              // Starting point
              Container(
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                padding: const EdgeInsets.only(left: AppSpacing.md),
                child: Row(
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
                      child: LocationSearchField(
                        controller: _fromController,
                        hintText: 'Starting point',
                        icon: Icons.location_on,
                        onSelected: (place) async {
                          setState(() {
                            _fromPlace = place;
                            _fromController.text = place.fullAddress;
                          });
                          await _recalculatePricing();
                        },
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 0,
                          vertical: AppSpacing.md,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              // Destination
              Container(
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                padding: const EdgeInsets.only(left: AppSpacing.md),
                child: Row(
                  children: [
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
                      child: LocationSearchField(
                        controller: _toController,
                        hintText: 'Destination',
                        icon: Icons.location_on,
                        onSelected: (place) async {
                          setState(() {
                            _toPlace = place;
                            _toController.text = place.fullAddress;
                          });
                          await _recalculatePricing();
                        },
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 0,
                          vertical: AppSpacing.md,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Display intermediate stops
              if (_intermediateStops.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                ...List.generate(_intermediateStops.length, (index) {
                  final sortedStops = List<IntermediateStop>.from(
                    _intermediateStops,
                  )..sort((a, b) => a.order.compareTo(b.order));
                  final stop = sortedStops[index];
                  final isFirst = index == 0;
                  final isLast = index == sortedStops.length - 1;

                  return Column(
                    children: [
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.backgroundLight,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        padding: const EdgeInsets.only(left: AppSpacing.md),
                        child: Row(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.cardWhite,
                                  width: 2,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  '${stop.order}',
                                  style: TextStyle(
                                    color: AppColors.cardWhite,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    stop.address,
                                    style: AppTypography.bodyMedium.copyWith(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (stop.segmentDistanceKm > 0)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.straighten,
                                            size: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${stop.segmentDistanceKm.toStringAsFixed(1)} km',
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                          ),
                                          const SizedBox(width: 8),
                                          Icon(
                                            Icons.currency_rupee,
                                            size: 12,
                                            color: AppColors.primaryGreen,
                                          ),
                                          const SizedBox(width: 2),
                                          Text(
                                            '${stop.segmentPricePerSeat.toStringAsFixed(2)}/seat',
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                                  color: AppColors.primaryGreen,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            // Reorder buttons
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    Icons.arrow_upward,
                                    size: 16,
                                    color: isFirst
                                        ? Colors.grey[300]
                                        : AppColors.primaryGreen,
                                  ),
                                  onPressed: isFirst
                                      ? null
                                      : () => _reorderStop(stop, true),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.arrow_downward,
                                    size: 16,
                                    color: isLast
                                        ? Colors.grey[300]
                                        : AppColors.primaryGreen,
                                  ),
                                  onPressed: isLast
                                      ? null
                                      : () => _reorderStop(stop, false),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              color: AppColors.error,
                              onPressed: () => _removeIntermediateStop(stop),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }),
              ],
              const SizedBox(height: AppSpacing.md),
              // Add stop button
              OutlinedButton.icon(
                onPressed: () async {
                  // Show location picker to add stop
                  final result = await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => Scaffold(
                        appBar: AppBar(
                          title: const Text('Add Stop'),
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: Colors.white,
                        ),
                        body: LocationSearchField(
                          controller: TextEditingController(),
                          hintText: 'Search for a location',
                          icon: Icons.search,
                          onSelected: (place) {
                            Navigator.pop(context, place);
                          },
                        ),
                      ),
                    ),
                  );
                  if (result != null && result is PlaceSuggestion) {
                    await _addIntermediateStop(result);
                  }
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add stop'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryGreen,
                  side: const BorderSide(color: AppColors.primaryGreen),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLocationField({
    required TextEditingController controller,
    required String hintText,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: AppColors.backgroundLight,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: iconColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                controller.text.isEmpty ? hintText : controller.text,
                style: AppTypography.bodyMedium.copyWith(
                  color: controller.text.isEmpty
                      ? AppColors.textSecondary
                      : AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // When? Section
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
      onTap: _selectDate,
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
                DateFormat('dd MM yyyy').format(_selectedDate),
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
      onTap: _selectTime,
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
                _selectedTime.format(context),
                style: AppTypography.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Seats & Price Section
  Widget _buildSeatsPriceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Seats & Price',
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
            children: [
              // Available Seats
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
                        onPressed: () async {
                          if (_selectedSeats > 1) {
                            setState(() => _selectedSeats--);
                            await _recalculatePricing();
                          }
                        },
                        icon: const Icon(Icons.remove_circle_outline),
                        color: AppColors.textSecondary,
                        iconSize: 24,
                      ),
                      Text(
                        '$_selectedSeats',
                        style: AppTypography.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: () async {
                          setState(() => _selectedSeats++);
                          await _recalculatePricing();
                        },
                        icon: const Icon(Icons.add_circle_outline),
                        color: AppColors.primaryGreen,
                        iconSize: 24,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              // Price per seat
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.attach_money,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: TextField(
                          controller: _priceController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d+\.?\d{0,2}'),
                            ),
                          ],
                          decoration: InputDecoration(
                            hintText: _suggestedPricePerSeat > 0
                                ? _suggestedPricePerSeat.toStringAsFixed(2)
                                : '0.00',
                            border: InputBorder.none,
                            hintStyle: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            errorText: _getPriceErrorText(),
                          ),
                          style: AppTypography.bodyLarge.copyWith(
                            fontWeight: FontWeight.w600,
                            color: _getPriceErrorText() != null
                                ? AppColors.error
                                : null,
                          ),
                          onChanged: (value) {
                            setState(() {});
                            // Validate and cap at maximum in real-time
                            final price = double.tryParse(value.trim());
                            if (price != null &&
                                _maxPricePerSeat > 0 &&
                                price > _maxPricePerSeat) {
                              // Don't update immediately to allow user to see the error
                              // The validation will catch it on submit
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (_suggestedPricePerSeat > 0)
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 14,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Recommended Price (System Calculated): ${formatInr(_suggestedPricePerSeat)} per seat',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.primaryGreen,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  if (_maxPricePerSeat > 0 && _suggestedPricePerSeat > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Maximum allowed: ${formatInr(_maxPricePerSeat)} per seat',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                          if (_intermediateStops.isNotEmpty)
                            Text(
                              'Total route: ${_distanceKm.toStringAsFixed(1)} km (${_intermediateStops.length + 1} segments) × ₹2.5',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                            )
                          else
                            Text(
                              'Distance: ${_distanceKm.toStringAsFixed(1)} km × ₹2.5',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 11,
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
      ],
    );
  }

  // Vehicle Section
  Widget _buildVehicleSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vehicle',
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
          child: Row(
            children: [
              Icon(
                Icons.directions_car,
                size: 32,
                color: AppColors.primaryGreen,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!_vehicleLoaded)
                      Text(
                        'Loading vehicle...',
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                      )
                    else if (_currentVehicle == null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'No vehicle added',
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.error,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Add a vehicle in Profile > My Vehicles',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _vehicleController.text.isEmpty
                                ? '${_currentVehicle!.brand} ${_currentVehicle!.model}'
                                : _vehicleController.text,
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_plateController.text.isEmpty ? _currentVehicle!.registrationNumber : _plateController.text} - ${_vehicleColorController.text.isEmpty ? _currentVehicle!.color : _vehicleColorController.text}',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () async {
                  if (_currentVehicle == null) {
                    // If no vehicle, navigate to add vehicle screen
                    final result = await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const EditVehicleScreen(),
                      ),
                    );
                    // Reload vehicle after returning
                    if (result == true || mounted) {
                      await _loadVehicleFromProfile();
                    }
                  } else {
                    // Edit existing vehicle
                    final result = await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            EditVehicleScreen(vehicle: _currentVehicle),
                      ),
                    );
                    // Reload vehicle after returning
                    if (result == true || mounted) {
                      await _loadVehicleFromProfile();
                    }
                  }
                },
                child: const Text('Change'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Additional Details Section
  Widget _buildAdditionalDetailsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Additional Details',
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
          child: TextField(
            controller: _customNotesController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText:
                  'Add any additional information for passengers (pickup points, luggage capacity, etc.)',
              border: InputBorder.none,
              hintStyle: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            style: AppTypography.bodyMedium,
          ),
        ),
      ],
    );
  }

  // Preferences Section
  Widget _buildPreferencesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Preferences',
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
            children: [
              _buildPreferenceToggle(
                title: 'Instant Booking',
                subtitle: 'Passengers can book instantly',
                value: _instantBooking,
                onChanged: (value) => setState(() => _instantBooking = value),
              ),
              const Divider(height: AppSpacing.xl),
              _buildPreferenceToggle(
                title: 'Pet Friendly',
                subtitle: 'Pets are welcome in the vehicle',
                value: _petFriendly,
                onChanged: (value) => setState(() => _petFriendly = value),
              ),
              const Divider(height: AppSpacing.xl),
              _buildPreferenceToggle(
                title: 'No Smoking',
                subtitle: 'Smoking not allowed',
                value: !_smokingAllowed,
                onChanged: (value) => setState(() => _smokingAllowed = !value),
              ),
              const Divider(height: AppSpacing.xl),
              _buildPreferenceToggle(
                title: 'WiFi',
                subtitle: 'Free WiFi available',
                value: _hasWiFi,
                onChanged: (value) => setState(() => _hasWiFi = value),
              ),
              const Divider(height: AppSpacing.xl),
              _buildPreferenceToggle(
                title: 'Phone Charging',
                subtitle: 'Phone charging ports available',
                value: _hasPhoneCharging,
                onChanged: (value) => setState(() => _hasPhoneCharging = value),
              ),
              const Divider(height: AppSpacing.xl),
              _buildPreferenceToggle(
                title: 'Luggage Space',
                subtitle: 'Adequate luggage storage space',
                value: _hasLuggageSpace,
                onChanged: (value) => setState(() => _hasLuggageSpace = value),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPreferenceToggle({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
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
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: AppColors.primaryGreenDark,
        ),
      ],
    );
  }

  // Repeat Schedule Section
  Widget _buildRepeatScheduleSection() {
    final days = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Repeat Schedule (Optional)',
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(7, (index) {
            // Map index to day: 0=Sunday(7), 1=Monday(1), 2=Tuesday(2), etc.
            final dayIndex = index == 0 ? 7 : index;
            final isSelected = _selectedRepeatDays.contains(dayIndex);
            return GestureDetector(
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedRepeatDays.remove(dayIndex);
                  } else {
                    _selectedRepeatDays.add(dayIndex);
                  }
                });
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primaryGreenDark
                      : AppColors.cardWhite,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryGreenDark
                        : AppColors.borderLight,
                  ),
                  boxShadow: isSelected ? AppShadows.cardShadow : null,
                ),
                child: Center(
                  child: Text(
                    days[index],
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  // Footer with Estimated Earnings and Publish Button
  Widget _buildFooter() {
    final price = double.tryParse(_priceController.text) ?? 0.0;
    final estimatedEarnings = price * _selectedSeats;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        border: Border(top: BorderSide(color: AppColors.borderLight, width: 1)),
        boxShadow: AppShadows.bottomNavShadow,
      ),
      child: SafeArea(
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Estimated earnings',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '₹${estimatedEarnings.toStringAsFixed(2)}',
                  style: AppTypography.titleLarge.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: _isLoading ? null : _publishRide,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreenDark,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.md,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                elevation: 0,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      'Publish Ride',
                      style: AppTypography.bodyMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// Custom location input widget matching the design
class _CustomLocationInput extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final bool isFilled;
  final bool showPlusIcon;
  final Function(PlaceSuggestion) onSelected;

  const _CustomLocationInput({
    required this.controller,
    required this.hintText,
    required this.icon,
    required this.isFilled,
    this.showPlusIcon = false,
    required this.onSelected,
  });

  @override
  State<_CustomLocationInput> createState() => _CustomLocationInputState();
}

class _CustomLocationInputState extends State<_CustomLocationInput> {
  final _focusNode = FocusNode();
  final _layerLink = LayerLink();
  final _service = LocationService();
  OverlayEntry? _overlayEntry;
  List<PlaceSuggestion> _suggestions = [];
  Timer? _debounce;
  bool _loading = false;
  final GlobalKey _fieldKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _removeOverlay();
    _debounce?.cancel();
    _focusNode.dispose();
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      _removeOverlay();
    } else if (widget.controller.text.isNotEmpty) {
      _fetchSuggestions(widget.controller.text);
    }
  }

  void _onChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      final query = widget.controller.text.trim();
      if (query.isNotEmpty && _focusNode.hasFocus) {
        _fetchSuggestions(query);
      } else {
        _suggestions = [];
        _removeOverlay();
      }
    });
  }

  Future<void> _fetchSuggestions(String query) async {
    try {
      setState(() => _loading = true);
      final results = await _service.searchPlaces(query);
      if (!mounted) return;
      setState(() => _suggestions = results);
    } catch (e) {
      _suggestions = [];
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
      _showOverlay();
    }
  }

  void _showOverlay() {
    if (!mounted) return;
    if (_overlayEntry == null) {
      _overlayEntry = OverlayEntry(builder: (context) => _buildOverlay());
      Overlay.of(context).insert(_overlayEntry!);
    } else {
      _overlayEntry!.markNeedsBuild();
    }
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  Widget _buildOverlay() {
    final box = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    final size = box?.size;
    final fieldWidth = size?.width ?? 300;
    final fieldHeight = size?.height ?? 56;

    return CompositedTransformFollower(
      link: _layerLink,
      showWhenUnlinked: false,
      offset: Offset(0, fieldHeight + 4),
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(16),
        color: PostRideColors.whiteCard,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: 300,
            minWidth: fieldWidth,
            maxWidth: fieldWidth,
          ),
          child: _loading
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: PostRideColors.primaryDarkGreen,
                    ),
                  ),
                )
              : (_suggestions.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'No suggestions found',
                          style: TextStyle(color: PostRideColors.textSecondary),
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemBuilder: (context, index) {
                          final s = _suggestions[index];
                          return Material(
                            color: Colors.transparent,
                            child: ListTile(
                              dense: true,
                              leading: Icon(
                                Icons.place,
                                color: PostRideColors.primaryDarkGreen,
                                size: 20,
                              ),
                              title: Text(
                                s.primaryText,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: PostRideColors.textPrimary,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                s.fullAddress,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: PostRideColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              onTap: () {
                                widget.controller.text = s.fullAddress;
                                widget.onSelected(s);
                                _removeOverlay();
                                _focusNode.unfocus();
                                HapticFeedback.selectionClick();
                              },
                            ),
                          );
                        },
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: PostRideColors.dividerLine,
                        ),
                        itemCount: _suggestions.length,
                      )),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: Container(
        key: _fieldKey,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        child: Row(
          children: [
            Icon(
              widget.icon,
              color: widget.isFilled
                  ? PostRideColors.primaryDarkGreen
                  : PostRideColors.inactiveIconGrey,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: PostRideColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  hintStyle: const TextStyle(
                    color: Color(
                      0xFF2A2A2A,
                    ), // Slight black on white background
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                ),
                onTap: () {
                  if (widget.controller.text.trim().isNotEmpty) {
                    _fetchSuggestions(widget.controller.text.trim());
                  }
                },
                onSubmitted: (_) {
                  _removeOverlay();
                  _focusNode.unfocus();
                },
              ),
            ),
            if (widget.showPlusIcon)
              Icon(Icons.add, color: PostRideColors.inactiveIconGrey, size: 20),
          ],
        ),
      ),
    );
  }
}

// Custom painter for dotted line
class DottedLinePainter extends CustomPainter {
  final Color color;

  DottedLinePainter({this.color = PostRideColors.dividerLine});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    const dashHeight = 4.0;
    const dashSpace = 4.0;
    double startY = 0;

    while (startY < size.height) {
      canvas.drawLine(Offset(0, startY), Offset(0, startY + dashHeight), paint);
      startY += dashHeight + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
