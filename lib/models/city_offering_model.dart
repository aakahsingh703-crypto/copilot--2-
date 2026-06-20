/// Model for cities along the route where driver can offer rides
class CityOffering {
  final String cityName;
  final String address;
  final double lat;
  final double lng;
  final String placeId;
  final int order; // Order along the route (0 = source, 1, 2, ...)
  final bool
  driverOffersRide; // Whether driver wants to offer rides from/to this city
  final double distanceFromStart; // Distance from starting point in km
  final double
  estimatedArrivalTime; // Estimated arrival time in seconds from start

  const CityOffering({
    required this.cityName,
    required this.address,
    required this.lat,
    required this.lng,
    required this.placeId,
    required this.order,
    this.driverOffersRide = false,
    this.distanceFromStart = 0.0,
    this.estimatedArrivalTime = 0.0,
  });

  Map<String, dynamic> toJson() => {
    'cityName': cityName,
    'address': address,
    'lat': lat,
    'lng': lng,
    'placeId': placeId,
    'order': order,
    'driverOffersRide': driverOffersRide,
    'distanceFromStart': distanceFromStart,
    'estimatedArrivalTime': estimatedArrivalTime,
  };

  factory CityOffering.fromJson(Map<String, dynamic> json) => CityOffering(
    cityName: json['cityName'] ?? '',
    address: json['address'] ?? '',
    lat: (json['lat'] ?? 0.0).toDouble(),
    lng: (json['lng'] ?? 0.0).toDouble(),
    placeId: json['placeId'] ?? '',
    order: (json['order'] ?? 0) as int,
    driverOffersRide: json['driverOffersRide'] ?? false,
    distanceFromStart: (json['distanceFromStart'] ?? 0.0).toDouble(),
    estimatedArrivalTime: (json['estimatedArrivalTime'] ?? 0.0).toDouble(),
  );

  CityOffering copyWith({
    String? cityName,
    String? address,
    double? lat,
    double? lng,
    String? placeId,
    int? order,
    bool? driverOffersRide,
    double? distanceFromStart,
    double? estimatedArrivalTime,
  }) => CityOffering(
    cityName: cityName ?? this.cityName,
    address: address ?? this.address,
    lat: lat ?? this.lat,
    lng: lng ?? this.lng,
    placeId: placeId ?? this.placeId,
    order: order ?? this.order,
    driverOffersRide: driverOffersRide ?? this.driverOffersRide,
    distanceFromStart: distanceFromStart ?? this.distanceFromStart,
    estimatedArrivalTime: estimatedArrivalTime ?? this.estimatedArrivalTime,
  );
}
