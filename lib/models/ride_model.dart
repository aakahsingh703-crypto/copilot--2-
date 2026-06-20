import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/models/city_offering_model.dart';

class IntermediateStop {
  final String address;
  final double lat;
  final double lng;
  final String placeId;
  final int order; // Order in the route (1, 2, 3, etc.)
  final double segmentDistanceKm; // Distance from previous stop to this stop
  final double
  segmentPricePerSeat; // Price for this segment (distance * 2.5 / seats)
  final bool bookingAllowed; // Whether passengers can book from/to this stop

  const IntermediateStop({
    required this.address,
    required this.lat,
    required this.lng,
    required this.placeId,
    required this.order,
    this.segmentDistanceKm = 0.0,
    this.segmentPricePerSeat = 0.0,
    this.bookingAllowed = true, // Default to true for backward compatibility
  });

  Map<String, dynamic> toJson() => {
    'address': address,
    'lat': lat,
    'lng': lng,
    'placeId': placeId,
    'order': order,
    'segmentDistanceKm': segmentDistanceKm,
    'segmentPricePerSeat': segmentPricePerSeat,
    'bookingAllowed': bookingAllowed,
  };

  factory IntermediateStop.fromJson(Map<String, dynamic> json) =>
      IntermediateStop(
        address: json['address'] ?? '',
        lat: (json['lat'] ?? 0.0).toDouble(),
        lng: (json['lng'] ?? 0.0).toDouble(),
        placeId: json['placeId'] ?? '',
        order: (json['order'] ?? 0).toInt(),
        segmentDistanceKm: (json['segmentDistanceKm'] ?? 0.0).toDouble(),
        segmentPricePerSeat: (json['segmentPricePerSeat'] ?? 0.0).toDouble(),
        bookingAllowed:
            json['bookingAllowed'] ??
            true, // Default to true for backward compatibility
      );

  IntermediateStop copyWith({
    String? address,
    double? lat,
    double? lng,
    String? placeId,
    int? order,
    double? segmentDistanceKm,
    double? segmentPricePerSeat,
    bool? bookingAllowed,
  }) => IntermediateStop(
    address: address ?? this.address,
    lat: lat ?? this.lat,
    lng: lng ?? this.lng,
    placeId: placeId ?? this.placeId,
    order: order ?? this.order,
    segmentDistanceKm: segmentDistanceKm ?? this.segmentDistanceKm,
    segmentPricePerSeat: segmentPricePerSeat ?? this.segmentPricePerSeat,
    bookingAllowed: bookingAllowed ?? this.bookingAllowed,
  );
}

class RidePassenger {
  final String passengerId;
  final String passengerName;
  final String passengerGender; // 'male' | 'female' | 'prefer_not_to_say'
  final String bookingId;
  final String bookingStatus; // 'confirmed' | 'cancelled'
  final DateTime bookedAt;

  const RidePassenger({
    required this.passengerId,
    required this.passengerName,
    required this.passengerGender,
    required this.bookingId,
    required this.bookingStatus,
    required this.bookedAt,
  });

  Map<String, dynamic> toJson() => {
    'passenger_id': passengerId,
    'passenger_name': passengerName,
    'passenger_gender': passengerGender,
    'booking_id': bookingId,
    'booking_status': bookingStatus,
    'booked_at': Timestamp.fromDate(bookedAt),
  };

  factory RidePassenger.fromJson(Map<String, dynamic> json) => RidePassenger(
    passengerId: (json['passenger_id'] ?? '') as String,
    passengerName: (json['passenger_name'] ?? '') as String,
    passengerGender:
        (json['passenger_gender'] ?? 'prefer_not_to_say') as String,
    bookingId: (json['booking_id'] ?? '') as String,
    bookingStatus: (json['booking_status'] ?? 'confirmed') as String,
    bookedAt: (json['booked_at'] is Timestamp)
        ? (json['booked_at'] as Timestamp).toDate()
        : DateTime.tryParse(json['booked_at']?.toString() ?? '') ??
              DateTime.now(),
  );
}

class RideModel {
  final String id;
  final String driverId;
  final String driverName;
  final String driverPhoto;
  final double driverRating;
  final String departureCity;
  final String destinationCity;
  final DateTime date;
  final String time;
  final int availableSeats;
  final double pricePerSeat;
  final double
  recommendedPricePerSeat; // System-calculated recommended price (distance * 2.5 / seats)
  final String vehicleModel;
  final String numberPlate;
  final bool hasAC;
  // New optional metadata
  final bool petFriendly;
  final String ambience; // 'music' or 'silent' or ''
  // Amenities
  final bool hasWiFi;
  final bool hasPhoneCharging;
  final bool hasLuggageSpace;
  // Repeat ride settings
  final bool isRepeat;
  final List<int> repeatDays; // 1=Monday, 2=Tuesday, ..., 7=Sunday
  final String paymentMethod; // 'cash', 'cards', 'paypal'
  final List<String> invitedFriendIds; // List of user IDs invited
  // Location details
  final String departureAddress;
  final double departureLat;
  final double departureLng;
  final String departurePlaceId;
  final String destinationAddress;
  final double destinationLat;
  final double destinationLng;
  final String destinationPlaceId;
  // Route details (for intelligent search & pricing)
  final String routePolyline; // Encoded polyline from Google Directions API
  final double routeDistanceKm; // Total route distance in km
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<RidePassenger> bookedPassengers;

  // Extended features for comprehensive ride publishing
  // Round trip
  final bool isRoundTrip; // Whether this is a round trip ride
  final DateTime? returnDate; // Return date for round trip
  final String? returnTime; // Return time for round trip (formatted string)

  // Pricing
  final bool isPriceNegotiable; // true = negotiable, false = fixed
  final String currency; // 'USD', 'INR', etc.

  // Luggage allowances
  final bool allowsSmallBag;
  final bool allowsMediumBag;
  final bool allowsLargeLuggage;
  final bool allowsNoLuggage;

  // Detour settings
  final bool acceptsDetours;
  final double maxDetourKm; // Maximum detour distance in km
  final bool detourAffectsPricing; // Whether detours affect the price

  // Vehicle details (extended)
  final String vehicleColor;
  final String vehicleSeatLayout; // e.g., "2+2", "2+3", etc.
  final String vehicleId; // ID if multiple vehicles registered

  // Ride preferences (extended)
  final bool smokingAllowed;
  final bool womenOnly; // Women-only ride option
  final String musicPreference; // 'music', 'silent', 'conversation'

  // Intermediate stops
  final List<IntermediateStop> intermediateStops;

  // Route selection (from Google Maps multiple routes)
  final int?
  selectedRouteIndex; // Index of selected route from multiple options
  final String?
  selectedRouteSummary; // Summary of selected route (e.g., "via NH-30")

  // City offerings along the route
  final List<CityOffering> cityOfferings; // Cities where driver offers rides

  // Custom notes
  final String customNotes; // Meeting instructions, rules, etc.

  // Cancellation policy
  final String cancellationPolicy; // 'flexible', 'moderate', 'strict'

  // Draft status
  final bool isDraft; // true if saved as draft

  RideModel({
    required this.id,
    required this.driverId,
    required this.driverName,
    required this.driverPhoto,
    required this.driverRating,
    required this.departureCity,
    required this.destinationCity,
    required this.date,
    required this.time,
    required this.availableSeats,
    required this.pricePerSeat,
    this.recommendedPricePerSeat = 0.0,
    required this.vehicleModel,
    required this.numberPlate,
    this.hasAC = false,
    this.petFriendly = false,
    this.ambience = '',
    this.hasWiFi = false,
    this.hasPhoneCharging = false,
    this.hasLuggageSpace = false,
    this.isRepeat = false,
    this.repeatDays = const [],
    this.paymentMethod = 'cash',
    this.invitedFriendIds = const [],
    this.departureAddress = '',
    this.departureLat = 0.0,
    this.departureLng = 0.0,
    this.departurePlaceId = '',
    this.destinationAddress = '',
    this.destinationLat = 0.0,
    this.destinationLng = 0.0,
    this.destinationPlaceId = '',
    this.routePolyline = '',
    this.routeDistanceKm = 0.0,
    this.status = 'active',
    required this.createdAt,
    required this.updatedAt,
    this.bookedPassengers = const [],
    // Extended features defaults
    this.isRoundTrip = false,
    this.returnDate,
    this.returnTime,
    this.isPriceNegotiable = false,
    this.currency = 'INR',
    this.allowsSmallBag = true,
    this.allowsMediumBag = true,
    this.allowsLargeLuggage = false,
    this.allowsNoLuggage = true,
    this.acceptsDetours = false,
    this.maxDetourKm = 0.0,
    this.detourAffectsPricing = false,
    this.vehicleColor = '',
    this.vehicleSeatLayout = '',
    this.vehicleId = '',
    this.smokingAllowed = false,
    this.womenOnly = false,
    this.musicPreference = 'music',
    this.intermediateStops = const [],
    this.selectedRouteIndex,
    this.selectedRouteSummary,
    this.cityOfferings = const [],
    this.customNotes = '',
    this.cancellationPolicy = 'moderate',
    this.isDraft = false,
  });

  static DateTime _parseDate(dynamic value) {
    if (value == null) return DateTime.now();
    try {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) return DateTime.parse(value);
      if (value is int) {
        // Heuristic: treat >= seconds since epoch; assume ms if large
        if (value > 1000000000000) {
          return DateTime.fromMillisecondsSinceEpoch(value);
        }
        if (value > 1000000000) {
          return DateTime.fromMillisecondsSinceEpoch(value * 1000);
        }
      }
    } catch (_) {}
    return DateTime.now();
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'driverId': driverId,
    'driverName': driverName,
    'driverPhoto': driverPhoto,
    'driverRating': driverRating,
    'departureCity': departureCity,
    'destinationCity': destinationCity,
    'date': Timestamp.fromDate(date),
    'time': time,
    'availableSeats': availableSeats,
    'pricePerSeat': pricePerSeat,
    'recommendedPricePerSeat': recommendedPricePerSeat,
    'vehicleModel': vehicleModel,
    'numberPlate': numberPlate,
    'hasAC': hasAC,
    'petFriendly': petFriendly,
    'ambience': ambience,
    'hasWiFi': hasWiFi,
    'hasPhoneCharging': hasPhoneCharging,
    'hasLuggageSpace': hasLuggageSpace,
    'isRepeat': isRepeat,
    'repeatDays': repeatDays,
    'paymentMethod': paymentMethod,
    'invitedFriendIds': invitedFriendIds,
    'departureAddress': departureAddress,
    'departureLat': departureLat,
    'departureLng': departureLng,
    'departurePlaceId': departurePlaceId,
    'destinationAddress': destinationAddress,
    'destinationLat': destinationLat,
    'destinationLng': destinationLng,
    'destinationPlaceId': destinationPlaceId,
    'routePolyline': routePolyline,
    'routeDistanceKm': routeDistanceKm,
    'status': status,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
    // Persist as an array of maps to keep read fast
    'booked_passengers': bookedPassengers.map((e) => e.toJson()).toList(),
    // Extended features
    'isRoundTrip': isRoundTrip,
    'returnDate': returnDate != null ? Timestamp.fromDate(returnDate!) : null,
    'returnTime': returnTime,
    'isPriceNegotiable': isPriceNegotiable,
    'currency': currency,
    'allowsSmallBag': allowsSmallBag,
    'allowsMediumBag': allowsMediumBag,
    'allowsLargeLuggage': allowsLargeLuggage,
    'allowsNoLuggage': allowsNoLuggage,
    'acceptsDetours': acceptsDetours,
    'maxDetourKm': maxDetourKm,
    'detourAffectsPricing': detourAffectsPricing,
    'vehicleColor': vehicleColor,
    'vehicleSeatLayout': vehicleSeatLayout,
    'vehicleId': vehicleId,
    'smokingAllowed': smokingAllowed,
    'womenOnly': womenOnly,
    'musicPreference': musicPreference,
    'intermediateStops': intermediateStops.map((e) => e.toJson()).toList(),
    'selectedRouteIndex': selectedRouteIndex,
    'selectedRouteSummary': selectedRouteSummary,
    'cityOfferings': cityOfferings.map((e) => e.toJson()).toList(),
    'customNotes': customNotes,
    'cancellationPolicy': cancellationPolicy,
    'isDraft': isDraft,
  };

  factory RideModel.fromJson(Map<String, dynamic> json) => RideModel(
    id: json['id'] ?? '',
    driverId: json['driverId'] ?? '',
    driverName: json['driverName'] ?? '',
    driverPhoto: json['driverPhoto'] ?? '',
    driverRating: (json['driverRating'] ?? 0.0).toDouble(),
    departureCity: json['departureCity'] ?? '',
    destinationCity: json['destinationCity'] ?? '',
    date: _parseDate(json['date']),
    time: json['time'] ?? '',
    availableSeats: json['availableSeats'] ?? 0,
    pricePerSeat: (json['pricePerSeat'] ?? 0.0).toDouble(),
    recommendedPricePerSeat: (json['recommendedPricePerSeat'] ?? 0.0)
        .toDouble(),
    vehicleModel: json['vehicleModel'] ?? '',
    numberPlate: json['numberPlate'] ?? '',
    hasAC: json['hasAC'] ?? false,
    petFriendly: json['petFriendly'] ?? false,
    ambience: json['ambience'] ?? '',
    hasWiFi: json['hasWiFi'] ?? false,
    hasPhoneCharging: json['hasPhoneCharging'] ?? false,
    hasLuggageSpace: json['hasLuggageSpace'] ?? false,
    isRepeat: json['isRepeat'] ?? false,
    repeatDays: ((json['repeatDays'] as List?) ?? const [])
        .map((e) => (e as num).toInt())
        .toList(),
    paymentMethod: json['paymentMethod'] ?? 'cash',
    invitedFriendIds: ((json['invitedFriendIds'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList(),
    departureAddress: json['departureAddress'] ?? '',
    departureLat: (json['departureLat'] ?? 0.0).toDouble(),
    departureLng: (json['departureLng'] ?? 0.0).toDouble(),
    departurePlaceId: json['departurePlaceId'] ?? '',
    destinationAddress: json['destinationAddress'] ?? '',
    destinationLat: (json['destinationLat'] ?? 0.0).toDouble(),
    destinationLng: (json['destinationLng'] ?? 0.0).toDouble(),
    destinationPlaceId: json['destinationPlaceId'] ?? '',
    routePolyline: json['routePolyline'] ?? '',
    routeDistanceKm: (json['routeDistanceKm'] ?? 0.0).toDouble(),
    status: json['status'] ?? 'active',
    createdAt: _parseDate(json['createdAt']),
    updatedAt: _parseDate(json['updatedAt']),
    bookedPassengers: ((json['booked_passengers'] as List?) ?? const [])
        .whereType<dynamic>()
        .map((e) => RidePassenger.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    // Extended features
    isRoundTrip: json['isRoundTrip'] ?? false,
    returnDate: json['returnDate'] != null
        ? _parseDate(json['returnDate'])
        : null,
    returnTime: json['returnTime'],
    isPriceNegotiable: json['isPriceNegotiable'] ?? false,
    currency: json['currency'] ?? 'INR',
    allowsSmallBag: json['allowsSmallBag'] ?? true,
    allowsMediumBag: json['allowsMediumBag'] ?? true,
    allowsLargeLuggage: json['allowsLargeLuggage'] ?? false,
    allowsNoLuggage: json['allowsNoLuggage'] ?? true,
    acceptsDetours: json['acceptsDetours'] ?? false,
    maxDetourKm: (json['maxDetourKm'] ?? 0.0).toDouble(),
    detourAffectsPricing: json['detourAffectsPricing'] ?? false,
    vehicleColor: json['vehicleColor'] ?? '',
    vehicleSeatLayout: json['vehicleSeatLayout'] ?? '',
    vehicleId: json['vehicleId'] ?? '',
    smokingAllowed: json['smokingAllowed'] ?? false,
    womenOnly: json['womenOnly'] ?? false,
    musicPreference: json['musicPreference'] ?? 'music',
    intermediateStops: ((json['intermediateStops'] as List?) ?? const [])
        .whereType<dynamic>()
        .map(
          (e) => IntermediateStop.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList(),
    selectedRouteIndex: json['selectedRouteIndex'] as int?,
    selectedRouteSummary: json['selectedRouteSummary'] as String?,
    cityOfferings: ((json['cityOfferings'] as List?) ?? const [])
        .whereType<dynamic>()
        .map((e) => CityOffering.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    customNotes: json['customNotes'] ?? '',
    cancellationPolicy: json['cancellationPolicy'] ?? 'moderate',
    isDraft: json['isDraft'] ?? false,
  );

  RideModel copyWith({
    String? id,
    String? driverId,
    String? driverName,
    String? driverPhoto,
    double? driverRating,
    String? departureCity,
    String? destinationCity,
    DateTime? date,
    String? time,
    int? availableSeats,
    double? pricePerSeat,
    double? recommendedPricePerSeat,
    String? vehicleModel,
    String? numberPlate,
    bool? hasAC,
    bool? petFriendly,
    String? ambience,
    bool? hasWiFi,
    bool? hasPhoneCharging,
    bool? hasLuggageSpace,
    bool? isRepeat,
    List<int>? repeatDays,
    String? paymentMethod,
    List<String>? invitedFriendIds,
    String? departureAddress,
    double? departureLat,
    double? departureLng,
    String? departurePlaceId,
    String? destinationAddress,
    double? destinationLat,
    double? destinationLng,
    String? destinationPlaceId,
    String? routePolyline,
    double? routeDistanceKm,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<RidePassenger>? bookedPassengers,
    bool? isRoundTrip,
    DateTime? returnDate,
    String? returnTime,
    bool? isPriceNegotiable,
    String? currency,
    bool? allowsSmallBag,
    bool? allowsMediumBag,
    bool? allowsLargeLuggage,
    bool? allowsNoLuggage,
    bool? acceptsDetours,
    double? maxDetourKm,
    bool? detourAffectsPricing,
    String? vehicleColor,
    String? vehicleSeatLayout,
    String? vehicleId,
    bool? smokingAllowed,
    bool? womenOnly,
    String? musicPreference,
    List<IntermediateStop>? intermediateStops,
    String? customNotes,
    String? cancellationPolicy,
    bool? isDraft,
  }) => RideModel(
    id: id ?? this.id,
    driverId: driverId ?? this.driverId,
    driverName: driverName ?? this.driverName,
    driverPhoto: driverPhoto ?? this.driverPhoto,
    driverRating: driverRating ?? this.driverRating,
    departureCity: departureCity ?? this.departureCity,
    destinationCity: destinationCity ?? this.destinationCity,
    date: date ?? this.date,
    time: time ?? this.time,
    availableSeats: availableSeats ?? this.availableSeats,
    pricePerSeat: pricePerSeat ?? this.pricePerSeat,
    recommendedPricePerSeat:
        recommendedPricePerSeat ?? this.recommendedPricePerSeat,
    vehicleModel: vehicleModel ?? this.vehicleModel,
    numberPlate: numberPlate ?? this.numberPlate,
    hasAC: hasAC ?? this.hasAC,
    petFriendly: petFriendly ?? this.petFriendly,
    ambience: ambience ?? this.ambience,
    hasWiFi: hasWiFi ?? this.hasWiFi,
    hasPhoneCharging: hasPhoneCharging ?? this.hasPhoneCharging,
    hasLuggageSpace: hasLuggageSpace ?? this.hasLuggageSpace,
    isRepeat: isRepeat ?? this.isRepeat,
    repeatDays: repeatDays ?? this.repeatDays,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    invitedFriendIds: invitedFriendIds ?? this.invitedFriendIds,
    departureAddress: departureAddress ?? this.departureAddress,
    departureLat: departureLat ?? this.departureLat,
    departureLng: departureLng ?? this.departureLng,
    departurePlaceId: departurePlaceId ?? this.departurePlaceId,
    destinationAddress: destinationAddress ?? this.destinationAddress,
    destinationLat: destinationLat ?? this.destinationLat,
    destinationLng: destinationLng ?? this.destinationLng,
    destinationPlaceId: destinationPlaceId ?? this.destinationPlaceId,
    routePolyline: routePolyline ?? this.routePolyline,
    routeDistanceKm: routeDistanceKm ?? this.routeDistanceKm,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    bookedPassengers: bookedPassengers ?? this.bookedPassengers,
    isRoundTrip: isRoundTrip ?? this.isRoundTrip,
    returnDate: returnDate ?? this.returnDate,
    returnTime: returnTime ?? this.returnTime,
    isPriceNegotiable: isPriceNegotiable ?? this.isPriceNegotiable,
    currency: currency ?? this.currency,
    allowsSmallBag: allowsSmallBag ?? this.allowsSmallBag,
    allowsMediumBag: allowsMediumBag ?? this.allowsMediumBag,
    allowsLargeLuggage: allowsLargeLuggage ?? this.allowsLargeLuggage,
    allowsNoLuggage: allowsNoLuggage ?? this.allowsNoLuggage,
    acceptsDetours: acceptsDetours ?? this.acceptsDetours,
    maxDetourKm: maxDetourKm ?? this.maxDetourKm,
    detourAffectsPricing: detourAffectsPricing ?? this.detourAffectsPricing,
    vehicleColor: vehicleColor ?? this.vehicleColor,
    vehicleSeatLayout: vehicleSeatLayout ?? this.vehicleSeatLayout,
    vehicleId: vehicleId ?? this.vehicleId,
    smokingAllowed: smokingAllowed ?? this.smokingAllowed,
    womenOnly: womenOnly ?? this.womenOnly,
    musicPreference: musicPreference ?? this.musicPreference,
    intermediateStops: intermediateStops ?? this.intermediateStops,
    customNotes: customNotes ?? this.customNotes,
    cancellationPolicy: cancellationPolicy ?? this.cancellationPolicy,
    isDraft: isDraft ?? this.isDraft,
  );
}
