import 'package:flutter/material.dart';
import 'package:copilot/models/ride_model.dart';

/// Comprehensive search filters for ride search
class SearchFilters {
  // Location filters
  final String? fromCity;
  final String? toCity;
  final double? fromLat;
  final double? fromLng;
  final double? toLat;
  final double? toLng;
  
  // Date filters
  final DateTime? exactDate;
  final int? flexibleDays; // +/- days from exactDate
  
  // Seat availability
  final int? minSeats;
  
  // Price range
  final double? minPrice;
  final double? maxPrice;
  
  // Departure time window
  final TimeOfDay? earliestTime;
  final TimeOfDay? latestTime;
  
  // Vehicle type
  final String? vehicleType;
  
  // Luggage
  final bool? allowsSmallBag;
  final bool? allowsMediumBag;
  final bool? allowsLargeLuggage;
  
  // Preferences
  final bool? womenOnly;
  final bool? smokingAllowed;
  final bool? petFriendly;
  final String? musicPreference; // 'music', 'silent', 'conversation'
  final bool? hasAC;
  
  // Driver verification
  final bool? verifiedDriver;
  
  // Detour acceptance
  final bool? acceptsDetours;
  
  // Route matching
  final double? maxProximityKm; // Maximum distance from route for pass-through matches
  
  const SearchFilters({
    this.fromCity,
    this.toCity,
    this.fromLat,
    this.fromLng,
    this.toLat,
    this.toLng,
    this.exactDate,
    this.flexibleDays,
    this.minSeats,
    this.minPrice,
    this.maxPrice,
    this.earliestTime,
    this.latestTime,
    this.vehicleType,
    this.allowsSmallBag,
    this.allowsMediumBag,
    this.allowsLargeLuggage,
    this.womenOnly,
    this.smokingAllowed,
    this.petFriendly,
    this.musicPreference,
    this.hasAC,
    this.verifiedDriver,
    this.acceptsDetours,
    this.maxProximityKm,
  });
  
  SearchFilters copyWith({
    String? fromCity,
    String? toCity,
    double? fromLat,
    double? fromLng,
    double? toLat,
    double? toLng,
    DateTime? exactDate,
    int? flexibleDays,
    int? minSeats,
    double? minPrice,
    double? maxPrice,
    TimeOfDay? earliestTime,
    TimeOfDay? latestTime,
    String? vehicleType,
    bool? allowsSmallBag,
    bool? allowsMediumBag,
    bool? allowsLargeLuggage,
    bool? womenOnly,
    bool? smokingAllowed,
    bool? petFriendly,
    String? musicPreference,
    bool? hasAC,
    bool? verifiedDriver,
    bool? acceptsDetours,
    double? maxProximityKm,
  }) {
    return SearchFilters(
      fromCity: fromCity ?? this.fromCity,
      toCity: toCity ?? this.toCity,
      fromLat: fromLat ?? this.fromLat,
      fromLng: fromLng ?? this.fromLng,
      toLat: toLat ?? this.toLat,
      toLng: toLng ?? this.toLng,
      exactDate: exactDate ?? this.exactDate,
      flexibleDays: flexibleDays ?? this.flexibleDays,
      minSeats: minSeats ?? this.minSeats,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      earliestTime: earliestTime ?? this.earliestTime,
      latestTime: latestTime ?? this.latestTime,
      vehicleType: vehicleType ?? this.vehicleType,
      allowsSmallBag: allowsSmallBag ?? this.allowsSmallBag,
      allowsMediumBag: allowsMediumBag ?? this.allowsMediumBag,
      allowsLargeLuggage: allowsLargeLuggage ?? this.allowsLargeLuggage,
      womenOnly: womenOnly ?? this.womenOnly,
      smokingAllowed: smokingAllowed ?? this.smokingAllowed,
      petFriendly: petFriendly ?? this.petFriendly,
      musicPreference: musicPreference ?? this.musicPreference,
      hasAC: hasAC ?? this.hasAC,
      verifiedDriver: verifiedDriver ?? this.verifiedDriver,
      acceptsDetours: acceptsDetours ?? this.acceptsDetours,
      maxProximityKm: maxProximityKm ?? this.maxProximityKm,
    );
  }
  
  /// Get date range based on exactDate and flexibleDays
  List<DateTime> getDateRange() {
    if (exactDate == null) return [];
    if (flexibleDays == null || flexibleDays == 0) {
      return [exactDate!];
    }
    final dates = <DateTime>[];
    for (int i = -flexibleDays!; i <= flexibleDays!; i++) {
      dates.add(exactDate!.add(Duration(days: i)));
    }
    return dates;
  }
  
  /// Check if a date is within the search range
  bool isDateInRange(DateTime date) {
    if (exactDate == null) return true;
    if (flexibleDays == null || flexibleDays == 0) {
      final startOfDay = DateTime(exactDate!.year, exactDate!.month, exactDate!.day);
      final endOfDay = DateTime(exactDate!.year, exactDate!.month, exactDate!.day, 23, 59, 59);
      return date.isAtSameMomentAs(startOfDay) ||
          (date.isAfter(startOfDay) && date.isBefore(endOfDay)) ||
          date.isAtSameMomentAs(endOfDay);
    }
    final minDate = exactDate!.subtract(Duration(days: flexibleDays!));
    final maxDate = exactDate!.add(Duration(days: flexibleDays!));
    final startOfMinDay = DateTime(minDate.year, minDate.month, minDate.day);
    final endOfMaxDay = DateTime(maxDate.year, maxDate.month, maxDate.day, 23, 59, 59);
    return date.isAfter(startOfMinDay.subtract(const Duration(seconds: 1))) &&
        date.isBefore(endOfMaxDay.add(const Duration(seconds: 1)));
  }
  
  /// Check if a time is within the time window
  bool isTimeInRange(TimeOfDay time) {
    if (earliestTime == null && latestTime == null) return true;
    final timeMinutes = time.hour * 60 + time.minute;
    if (earliestTime != null) {
      final earliestMinutes = earliestTime!.hour * 60 + earliestTime!.minute;
      if (timeMinutes < earliestMinutes) return false;
    }
    if (latestTime != null) {
      final latestMinutes = latestTime!.hour * 60 + latestTime!.minute;
      if (timeMinutes > latestMinutes) return false;
    }
    return true;
  }
}

/// Sort options for search results
enum SearchSortOption {
  lowestPrice,
  earliestDeparture,
  bestRatedDriver,
  closestPickupPoint,
  relevance, // Default: considers multiple factors
}

