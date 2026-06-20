import 'package:cloud_firestore/cloud_firestore.dart';

class BookingModel {
  final String id;
  final String rideId;
  final String passengerId;
  final String driverId;
  final String passengerName;
  final String passengerPhoto;
  final double passengerRating;
  final String departureCity;
  final String destinationCity;
  final DateTime date;
  final String time;
  final int seatsBooked;
  final double totalPrice;
  final String status;
  // Who cancelled this booking, if status == 'cancelled'. Values: 'driver' | 'passenger' | 'system' | ''
  final String cancelledBy;
  // Optional message from passenger to driver
  final String passengerMessage;
  // Optional reason for rejection from driver
  final String rejectionReason;
  // Timeout deadline for driver to respond (default 24 hours)
  final DateTime? timeoutAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  BookingModel({
    required this.id,
    required this.rideId,
    required this.passengerId,
    required this.driverId,
    required this.passengerName,
    required this.passengerPhoto,
    required this.passengerRating,
    required this.departureCity,
    required this.destinationCity,
    required this.date,
    required this.time,
    required this.seatsBooked,
    required this.totalPrice,
    this.status = 'pending',
    this.cancelledBy = '',
    this.passengerMessage = '',
    this.rejectionReason = '',
    this.timeoutAt,
    required this.createdAt,
    required this.updatedAt,
  });

  static DateTime _parseDate(dynamic value) {
    if (value == null) return DateTime.now();
    try {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) return DateTime.parse(value);
      if (value is int) {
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
    'rideId': rideId,
    'passengerId': passengerId,
    'driverId': driverId,
    'passengerName': passengerName,
    'passengerPhoto': passengerPhoto,
    'passengerRating': passengerRating,
    'departureCity': departureCity,
    'destinationCity': destinationCity,
    'date': Timestamp.fromDate(date),
    'time': time,
    'seatsBooked': seatsBooked,
    'totalPrice': totalPrice,
    'status': status,
    'cancelledBy': cancelledBy,
    'passengerMessage': passengerMessage,
    'rejectionReason': rejectionReason,
    'timeoutAt': timeoutAt != null ? Timestamp.fromDate(timeoutAt!) : null,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
  };

  factory BookingModel.fromJson(Map<String, dynamic> json) => BookingModel(
    id: json['id'] ?? '',
    rideId: json['rideId'] ?? '',
    passengerId: json['passengerId'] ?? '',
    driverId: json['driverId'] ?? '',
    passengerName: json['passengerName'] ?? '',
    passengerPhoto: json['passengerPhoto'] ?? '',
    passengerRating: (json['passengerRating'] ?? 0.0).toDouble(),
    departureCity: json['departureCity'] ?? '',
    destinationCity: json['destinationCity'] ?? '',
    date: _parseDate(json['date']),
    time: json['time'] ?? '',
    seatsBooked: json['seatsBooked'] ?? 1,
    totalPrice: (json['totalPrice'] ?? 0.0).toDouble(),
    status: json['status'] ?? 'pending',
    cancelledBy: json['cancelledBy'] ?? '',
    passengerMessage: json['passengerMessage'] ?? '',
    rejectionReason: json['rejectionReason'] ?? '',
    timeoutAt: json['timeoutAt'] != null ? _parseDate(json['timeoutAt']) : null,
    createdAt: _parseDate(json['createdAt']),
    updatedAt: _parseDate(json['updatedAt']),
  );

  BookingModel copyWith({
    String? id,
    String? rideId,
    String? passengerId,
    String? driverId,
    String? passengerName,
    String? passengerPhoto,
    double? passengerRating,
    String? departureCity,
    String? destinationCity,
    DateTime? date,
    String? time,
    int? seatsBooked,
    double? totalPrice,
    String? status,
    String? cancelledBy,
    String? passengerMessage,
    String? rejectionReason,
    DateTime? timeoutAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => BookingModel(
    id: id ?? this.id,
    rideId: rideId ?? this.rideId,
    passengerId: passengerId ?? this.passengerId,
    driverId: driverId ?? this.driverId,
    passengerName: passengerName ?? this.passengerName,
    passengerPhoto: passengerPhoto ?? this.passengerPhoto,
    passengerRating: passengerRating ?? this.passengerRating,
    departureCity: departureCity ?? this.departureCity,
    destinationCity: destinationCity ?? this.destinationCity,
    date: date ?? this.date,
    time: time ?? this.time,
    seatsBooked: seatsBooked ?? this.seatsBooked,
    totalPrice: totalPrice ?? this.totalPrice,
    status: status ?? this.status,
    cancelledBy: cancelledBy ?? this.cancelledBy,
    passengerMessage: passengerMessage ?? this.passengerMessage,
    rejectionReason: rejectionReason ?? this.rejectionReason,
    timeoutAt: timeoutAt ?? this.timeoutAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
