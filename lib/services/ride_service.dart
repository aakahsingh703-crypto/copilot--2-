import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/utils/pricing.dart';
import 'package:copilot/models/search_match.dart';
import 'package:copilot/utils/geo.dart';
import 'package:copilot/services/notification_service.dart';
import 'package:copilot/services/booking_service.dart';
import 'dart:async';

// RideService handles all ride-related Firestore operations
class RideService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();
  final BookingService _bookingService = BookingService();
  Timer? _expirationCheckTimer;

  Future<String> createRide(RideModel ride) async {
    try {
      // Enforce price ceiling before saving using recommended price
      final distanceKm = (ride.routeDistanceKm > 0)
          ? ride.routeDistanceKm
          : haversineKm(
              lat1: ride.departureLat,
              lon1: ride.departureLng,
              lat2: ride.destinationLat,
              lon2: ride.destinationLng,
            );
      // Use stored recommended price if available, otherwise calculate it
      final maxPrice = (ride.recommendedPricePerSeat > 0)
          ? ride.recommendedPricePerSeat
          : computeMaxPricePerSeat(
              distanceKm: distanceKm,
              seats: ride.availableSeats,
            );
      if (maxPrice > 0 && ride.pricePerSeat > maxPrice + 0.001) {
        throw Exception(
          "The entered price (${formatInr(ride.pricePerSeat)}) is higher than the maximum allowed fare of ${formatInr(maxPrice)} per seat for the calculated distance of ${distanceKm.toStringAsFixed(1)} km. Please enter a price within the allowed limit.",
        );
      }
      final data = ride.toJson();
      // Augment with GeoPoint fields for future geospatial indexing
      data['startGeo'] = GeoPoint(ride.departureLat, ride.departureLng);
      data['endGeo'] = GeoPoint(ride.destinationLat, ride.destinationLng);
      data['booked_passengers'] = data['booked_passengers'] ?? [];
      // Explicitly set status to 'active' and isDraft to false to ensure immediate visibility in search
      data['status'] = 'active';
      data['isDraft'] = false;
      final docRef = await _firestore.collection('rides').add(data);
      await docRef.update({'id': docRef.id});
      return docRef.id;
    } catch (e) {
      rethrow;
    }
  }

  Stream<List<RideModel>> getRides() {
    // Keep server query simple to avoid composite index requirements; filter client-side
    return _firestore
        .collection('rides')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) {
          final now = DateTime.now();
          final list = snapshot.docs
              .map((doc) => RideModel.fromJson(doc.data()))
              .where((r) {
                // Filter out invalid/empty rides
                // Must not be a draft
                if (r.isDraft) return false;
                // Must not be expired (check departure timestamp)
                if (_isRideExpired(r)) return false;
                // Must have valid date in the future
                if (!r.date.isAfter(now)) return false;
                // Must have non-empty departure and destination cities
                if (r.departureCity.trim().isEmpty ||
                    r.destinationCity.trim().isEmpty)
                  return false;
                // Must have valid driver information
                if (r.driverId.isEmpty || r.driverName.trim().isEmpty)
                  return false;
                // Must have positive available seats
                if (r.availableSeats <= 0) return false;
                // Must have valid price
                if (r.pricePerSeat <= 0) return false;
                // Must have valid vehicle information
                if (r.vehicleModel.trim().isEmpty) return false;
                return true;
              })
              .toList();
          list.sort((a, b) => a.date.compareTo(b.date));
          return list;
        });
  }

  Future<RideModel?> getRideById(String id) async {
    try {
      final doc = await _firestore.collection('rides').doc(id).get();
      if (doc.exists) {
        return RideModel.fromJson(doc.data()!);
      }
    } catch (e) {
      rethrow;
    }
    return null;
  }

  Stream<RideModel?> getRideStreamById(String id) {
    return _firestore.collection('rides').doc(id).snapshots().map((doc) {
      if (!doc.exists) return null;
      return RideModel.fromJson(doc.data()!);
    });
  }

  Stream<List<RideModel>> getDriverRides(String driverId) {
    // Get only active (non-expired) rides for driver
    // Avoid orderBy to prevent composite index requirement; sort client-side
    return _firestore
        .collection('rides')
        .where('driverId', isEqualTo: driverId)
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) {
          final now = DateTime.now();
          final list = snapshot.docs
              .map((doc) => RideModel.fromJson(doc.data()))
              .where((r) {
                // Filter out drafts and expired rides
                if (r.isDraft) return false;
                if (_isRideExpired(r)) return false;
                return true;
              })
              .toList();
          list.sort((a, b) => b.date.compareTo(a.date));
          return list;
        });
  }

  Stream<List<RideModel>> searchRides(
    String from,
    String to,
    DateTime date, {
    bool? petFriendly,
    String? ambience,
  }) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59);
    final fromNorm = from.trim().toLowerCase();
    final toNorm = to.trim().toLowerCase();

    // Keep server-side constraints minimal to avoid composite index; filter client-side.
    return _firestore
        .collection('rides')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) {
          final rides = snapshot.docs
              .map((doc) => RideModel.fromJson(doc.data()))
              .toList();
          final filtered = rides.where((ride) {
            // Exclude drafts to ensure only published rides appear in search
            if (ride.isDraft) return false;
            // Exclude expired rides
            if (_isRideExpired(ride)) return false;
            // Validate required fields
            if (ride.departureCity.trim().isEmpty ||
                ride.destinationCity.trim().isEmpty)
              return false;
            if (ride.driverId.isEmpty || ride.driverName.trim().isEmpty)
              return false;
            if (ride.availableSeats <= 0) return false;
            if (ride.pricePerSeat <= 0) return false;
            if (ride.vehicleModel.trim().isEmpty) return false;

            final dep = (ride.departureCity).trim().toLowerCase();
            final dest = (ride.destinationCity).trim().toLowerCase();
            final dateOk =
                (ride.date.isAtSameMomentAs(startOfDay)) ||
                (ride.date.isAfter(startOfDay) &&
                    ride.date.isBefore(endOfDay)) ||
                (ride.date.isAtSameMomentAs(endOfDay));
            final comfortOk =
                ((petFriendly == null ||
                    (petFriendly ? ride.petFriendly : true)) &&
                (ambience == null ||
                    ambience.isEmpty ||
                    ride.ambience == ambience));

            // Check if this is a valid booking segment (respects booking permissions)
            final isValidSegment = _isValidBookingSegment(
              ride,
              from,
              to,
              null, // No coordinates in simple search
              null,
              null,
              null,
            );

            // Check if ride matches based on city offerings or standard route
            bool matchesRoute = false;

            // First, check if it's a simple direct route match
            if (ride.intermediateStops.isEmpty && ride.cityOfferings.isEmpty) {
              matchesRoute = dep == fromNorm && dest == toNorm;
            } else {
              // For rides with city offerings or intermediate stops, check booking permissions
              matchesRoute = isValidSegment;

              // Also check if search matches any city offerings
              if (!matchesRoute && ride.cityOfferings.isNotEmpty) {
                final fromCityMatch = ride.cityOfferings.any(
                  (city) =>
                      city.driverOffersRide &&
                      (city.cityName.trim().toLowerCase() == fromNorm ||
                          city.address.trim().toLowerCase().contains(fromNorm)),
                );
                final toCityMatch = ride.cityOfferings.any(
                  (city) =>
                      city.driverOffersRide &&
                      (city.cityName.trim().toLowerCase() == toNorm ||
                          city.address.trim().toLowerCase().contains(toNorm)),
                );

                // Also check main source/destination
                final fromMainMatch =
                    dep == fromNorm ||
                    ride.departureAddress.trim().toLowerCase().contains(
                      fromNorm,
                    );
                final toMainMatch =
                    dest == toNorm ||
                    ride.destinationAddress.trim().toLowerCase().contains(
                      toNorm,
                    );

                // Match if: (from matches main source OR any offered city) AND
                //          (to matches main destination OR any offered city)
                matchesRoute =
                    (fromMainMatch || fromCityMatch) &&
                    (toMainMatch || toCityMatch);

                // Also check if it's a valid segment (from before to in route order)
                if (matchesRoute) {
                  matchesRoute = isValidSegment;
                }
              }
            }

            return matchesRoute && dateOk && comfortOk;
          }).toList();
          // Sort by date ascending for search results
          filtered.sort((a, b) => a.date.compareTo(b.date));
          return filtered;
        });
  }

  // Route-aware smart search: finds direct rides and rides passing near the requested path
  Stream<List<SearchMatch>> searchRidesSmart({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
    required String fromName,
    required String toName,
    required DateTime date,
    double proximityKm = 10.0,
    bool? petFriendly,
    String? ambience,
  }) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59);
    final fromNorm = fromName.trim().toLowerCase();
    final toNorm = toName.trim().toLowerCase();
    final fromPoint = GeoCoord(fromLat, fromLng);
    final toPoint = GeoCoord(toLat, toLng);
    final proximityMeters = proximityKm * 1000.0;

    return _firestore
        .collection('rides')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) {
          final rides = snapshot.docs
              .map((doc) => RideModel.fromJson(doc.data()))
              .toList();
          final List<SearchMatch> results = [];
          for (final ride in rides) {
            // Exclude drafts to ensure only published rides appear in search
            if (ride.isDraft) continue;
            // Exclude expired rides
            if (_isRideExpired(ride)) continue;
            // Validate required fields
            if (ride.departureCity.trim().isEmpty ||
                ride.destinationCity.trim().isEmpty)
              continue;
            if (ride.driverId.isEmpty || ride.driverName.trim().isEmpty)
              continue;
            if (ride.availableSeats <= 0) continue;
            if (ride.pricePerSeat <= 0) continue;
            if (ride.vehicleModel.trim().isEmpty) continue;

            // Date filter (day-level)
            final dateOk =
                (ride.date.isAtSameMomentAs(startOfDay)) ||
                (ride.date.isAfter(startOfDay) &&
                    ride.date.isBefore(endOfDay)) ||
                (ride.date.isAtSameMomentAs(endOfDay));
            if (!dateOk) continue;
            // Comfort filters if provided
            if (petFriendly == true && ride.petFriendly != true) continue;
            if (ambience != null &&
                ambience.isNotEmpty &&
                ride.ambience != ambience)
              continue;

            final dep = ride.departureCity.trim().toLowerCase();
            final dest = ride.destinationCity.trim().toLowerCase();

            // Check if this is a valid booking segment (respects booking permissions)
            final isValidSegment = _isValidBookingSegment(
              ride,
              fromName,
              toName,
              fromLat,
              fromLng,
              toLat,
              toLng,
            );

            // If ride has intermediate stops, must pass booking permission check
            if (ride.intermediateStops.isNotEmpty && !isValidSegment) {
              continue; // Skip rides where booking is not allowed for this segment
            }

            // 1) Direct match gets top priority (source to destination)
            if (dep == fromNorm && dest == toNorm) {
              // For multi-stop rides, verify booking is allowed
              if (ride.intermediateStops.isNotEmpty && !isValidSegment) {
                continue;
              }

              final segmentData = _calculateSegmentDistanceAndPrice(
                ride,
                fromName,
                toName,
                fromLat,
                fromLng,
                toLat,
                toLng,
              );

              final distanceKm = segmentData != null
                  ? segmentData['distanceKm']!
                  : ((ride.routeDistanceKm > 0)
                        ? ride.routeDistanceKm
                        : haversineKm(
                            lat1: ride.departureLat,
                            lon1: ride.departureLng,
                            lat2: ride.destinationLat,
                            lon2: ride.destinationLng,
                          ));

              final maxPrice = computeMaxPricePerSeat(
                distanceKm: distanceKm,
                seats: ride.availableSeats,
              );
              final displayPrice = segmentData != null
                  ? segmentData['pricePerSeat']!
                  : ((maxPrice > 0)
                        ? (ride.pricePerSeat <= maxPrice
                              ? ride.pricePerSeat
                              : maxPrice)
                        : ride.pricePerSeat);

              results.add(
                SearchMatch(
                  ride: ride,
                  type: MatchType.direct,
                  passengerFarePerSeat: displayPrice,
                  passengerDistanceKm: distanceKm,
                  passengerFromName: fromName,
                  passengerToName: toName,
                ),
              );
              continue;
            }

            // 2) Pass-through matching using route polyline (if available)
            // For multi-stop rides, first check if booking is allowed for this segment
            if (ride.intermediateStops.isNotEmpty && !isValidSegment) {
              continue; // Skip if booking not allowed
            }

            List<GeoCoord> path = [];
            if (ride.routePolyline.isNotEmpty) {
              path = decodePolyline(ride.routePolyline);
            } else {
              // Fallback to straight-line path between endpoints
              path = [
                GeoCoord(ride.departureLat, ride.departureLng),
                GeoCoord(ride.destinationLat, ride.destinationLng),
              ];
            }
            if (path.length < 2) continue;

            final dFrom = minDistanceToPath(fromPoint, path);
            final dTo = minDistanceToPath(toPoint, path);
            if (dFrom.meters > proximityMeters ||
                dTo.meters > proximityMeters) {
              continue; // too far from route
            }
            // Ensure correct direction along the path (from before to)
            final posFrom = dFrom.segmentIndex + dFrom.t;
            final posTo = dTo.segmentIndex + dTo.t;
            if (posFrom >= posTo) continue;

            // For multi-stop rides, verify the segment matches enabled stops
            if (ride.intermediateStops.isNotEmpty) {
              // Try to match to actual stops first
              final segmentData = _calculateSegmentDistanceAndPrice(
                ride,
                fromName,
                toName,
                fromLat,
                fromLng,
                toLat,
                toLng,
              );
              if (segmentData == null) {
                continue; // Segment not valid for booking
              }
              // Use calculated segment distance and price
              final passengerDistanceKm = segmentData['distanceKm']!;
              final farePerSeat = segmentData['pricePerSeat']!;

              results.add(
                SearchMatch(
                  ride: ride,
                  type: MatchType.passThrough,
                  passengerFarePerSeat: farePerSeat,
                  passengerDistanceKm: passengerDistanceKm,
                  passengerFromName: fromName,
                  passengerToName: toName,
                  fromProximityMeters: dFrom.meters,
                  toProximityMeters: dTo.meters,
                  label: 'Multi-Stop Route Match',
                ),
              );
              continue;
            }

            // For single-stop rides, use polyline-based calculation
            // Compute distance between the two positions along the path
            final passengerDistanceKm = pathDistanceBetweenPositionsKm(
              path,
              indexA: dFrom.segmentIndex,
              tA: dFrom.t,
              indexB: dTo.segmentIndex,
              tB: dTo.t,
            );
            if (passengerDistanceKm <= 0.1)
              continue; // ignore negligible segments

            final farePerSeat = computeSuggestedPricePerSeat(
              distanceKm: passengerDistanceKm,
              seats: ride.availableSeats,
            );
            results.add(
              SearchMatch(
                ride: ride,
                type: MatchType.passThrough,
                passengerFarePerSeat: farePerSeat,
                passengerDistanceKm: passengerDistanceKm,
                passengerFromName: fromName,
                passengerToName: toName,
                fromProximityMeters: dFrom.meters,
                toProximityMeters: dTo.meters,
                label: 'Route Match',
              ),
            );
          }

          // Sort: direct first, then pass-through by earliest date
          results.sort((a, b) {
            if (a.type != b.type) return a.type == MatchType.direct ? -1 : 1;
            return a.ride.date.compareTo(b.ride.date);
          });
          return results;
        });
  }

  Future<void> updateRide(String id, Map<String, dynamic> data) async {
    try {
      // Get old ride data to detect changes
      final oldRideDoc = await _firestore.collection('rides').doc(id).get();
      if (!oldRideDoc.exists) {
        throw Exception('Ride not found');
      }
      final oldData = oldRideDoc.data()!;
      final oldRide = RideModel.fromJson(oldData);

      // Prevent updates to expired or cancelled rides
      if (oldRide.status == 'expired' ||
          oldRide.status == 'completed' ||
          oldRide.status == 'cancelled') {
        throw Exception(
          'Cannot modify an expired, completed, or cancelled ride. Please create a new ride.',
        );
      }

      // Check if ride has expired (even if status hasn't been updated yet)
      if (_isRideExpired(oldRide)) {
        throw Exception(
          'Cannot modify a ride whose departure time has passed. Please create a new ride.',
        );
      }

      // Validate price if it's being updated
      if (data.containsKey('pricePerSeat')) {
        final newPrice = (data['pricePerSeat'] as num).toDouble();
        final distanceKm = (oldRide.routeDistanceKm > 0)
            ? oldRide.routeDistanceKm
            : haversineKm(
                lat1: oldRide.departureLat,
                lon1: oldRide.departureLng,
                lat2: oldRide.destinationLat,
                lon2: oldRide.destinationLng,
              );
        // Use stored recommended price if available, otherwise calculate it
        final maxPrice = (oldRide.recommendedPricePerSeat > 0)
            ? oldRide.recommendedPricePerSeat
            : computeMaxPricePerSeat(
                distanceKm: distanceKm,
                seats: oldRide.availableSeats,
              );
        if (maxPrice > 0 && newPrice > maxPrice + 0.001) {
          throw Exception(
            "The entered price (${formatInr(newPrice)}) is higher than the maximum allowed fare of ${formatInr(maxPrice)} per seat for the calculated distance of ${distanceKm.toStringAsFixed(1)} km. Please enter a price within the allowed limit.",
          );
        }
      }

      data['updatedAt'] = Timestamp.now();
      await _firestore.collection('rides').doc(id).update(data);

      // Notify passengers of ride updates (except for rescheduling which is handled separately)
      try {
        final confirmedPassengerIds = await _bookingService
            .getConfirmedPassengerIdsForRide(id);
        if (confirmedPassengerIds.isNotEmpty) {
          final changes = <String>[];

          // Check for seat changes
          if (data.containsKey('availableSeats')) {
            final oldSeats = (oldData['availableSeats'] ?? 0) as int;
            final newSeats = data['availableSeats'] as int;
            if (oldSeats != newSeats) {
              changes.add(
                'Available seats changed from $oldSeats to $newSeats',
              );
            }
          }

          // Check for other updates (date/time rescheduling is handled separately in edit_ride_sheet)
          if (data.containsKey('departureAddress') ||
              data.containsKey('destinationAddress') ||
              data.containsKey('ambience') ||
              data.containsKey('petFriendly')) {
            changes.add('Ride details have been updated');
          }

          if (changes.isNotEmpty) {
            await _notificationService.notifyUsers(
              userIds: confirmedPassengerIds,
              title: 'Ride Updated',
              body: changes.join('. '),
              extra: {'type': 'ride_updated', 'rideId': id},
            );
          }
        }
      } catch (_) {
        // Ignore notification errors
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Cancel a ride and cancel all associated bookings
  Future<void> cancelRide(String id, String driverId) async {
    try {
      // Verify driver owns the ride
      final rideDoc = await _firestore.collection('rides').doc(id).get();
      if (!rideDoc.exists) {
        throw Exception('Ride not found');
      }
      final rideData = rideDoc.data()!;
      if (rideData['driverId'] != driverId) {
        throw Exception('Only the driver can cancel their ride');
      }

      // Cancel all pending and confirmed bookings for this ride
      final bookings = await _firestore
          .collection('bookings')
          .where('rideId', isEqualTo: id)
          .where('status', whereIn: ['pending', 'confirmed'])
          .get();

      final batch = _firestore.batch();

      // Cancel all bookings
      for (final bookingDoc in bookings.docs) {
        batch.update(bookingDoc.reference, {
          'status': 'cancelled',
          'cancelledBy': 'driver',
          'updatedAt': Timestamp.now(),
        });
      }

      // Update ride status
      batch.update(_firestore.collection('rides').doc(id), {
        'status': 'cancelled',
        'updatedAt': Timestamp.now(),
      });

      await batch.commit();

      // Notify all affected passengers
      final passengerIds = bookings.docs
          .map((doc) => doc.data()['passengerId'] as String)
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();

      if (passengerIds.isNotEmpty) {
        await _notificationService.notifyUsers(
          userIds: passengerIds,
          title: 'Ride Cancelled',
          body:
              'The driver has cancelled the ride. Your booking has been cancelled.',
          extra: {'type': 'ride_cancelled', 'rideId': id},
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Delete a ride (legacy method - use cancelRide instead)
  Future<void> deleteRide(String id) async {
    try {
      await _firestore.collection('rides').doc(id).update({
        'status': 'cancelled',
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Mark a ride as completed
  Future<void> completeRide(String id, String driverId) async {
    try {
      // Verify driver owns the ride
      final rideDoc = await _firestore.collection('rides').doc(id).get();
      if (!rideDoc.exists) {
        throw Exception('Ride not found');
      }
      final rideData = rideDoc.data()!;
      if (rideData['driverId'] != driverId) {
        throw Exception('Only the driver can complete their ride');
      }

      // Update ride status to completed
      await _firestore.collection('rides').doc(id).update({
        'status': 'completed',
        'updatedAt': Timestamp.now(),
      });

      // Notify all confirmed passengers
      final confirmedBookings = await _firestore
          .collection('bookings')
          .where('rideId', isEqualTo: id)
          .where('status', isEqualTo: 'confirmed')
          .get();

      final passengerIds = confirmedBookings.docs
          .map((doc) => doc.data()['passengerId'] as String)
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();

      if (passengerIds.isNotEmpty) {
        await _notificationService.notifyUsers(
          userIds: passengerIds,
          title: 'Ride Completed',
          body:
              'The ride has been completed. You can now rate your experience.',
          extra: {'type': 'ride_completed', 'rideId': id},
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateAvailableSeats(String rideId, int seats) async {
    try {
      // Get old seat count
      final rideDoc = await _firestore.collection('rides').doc(rideId).get();
      if (!rideDoc.exists) {
        throw Exception('Ride not found');
      }
      final ride = RideModel.fromJson(rideDoc.data()!);

      // Prevent updates to expired or cancelled rides
      if (ride.status == 'expired' ||
          ride.status == 'completed' ||
          ride.status == 'cancelled') {
        throw Exception(
          'Cannot modify an expired, completed, or cancelled ride.',
        );
      }

      // Check if ride has expired (even if status hasn't been updated yet)
      if (_isRideExpired(ride)) {
        throw Exception(
          'Cannot modify a ride whose departure time has passed.',
        );
      }

      final oldSeats = (rideDoc.data()?['availableSeats'] ?? 0) as int;

      await _firestore.collection('rides').doc(rideId).update({
        'availableSeats': seats,
        'updatedAt': Timestamp.now(),
      });

      // Notify confirmed passengers of seat changes
      if (oldSeats != seats) {
        try {
          final confirmedPassengerIds = await _bookingService
              .getConfirmedPassengerIdsForRide(rideId);
          if (confirmedPassengerIds.isNotEmpty) {
            final seatChange = seats > oldSeats ? 'increased' : 'decreased';
            await _notificationService.notifyUsers(
              userIds: confirmedPassengerIds,
              title: 'Seat Availability Updated',
              body:
                  'Available seats have $seatChange from $oldSeats to $seats for your ride.',
              extra: {
                'type': 'seat_update',
                'rideId': rideId,
                'oldSeats': oldSeats,
                'newSeats': seats,
              },
            );
          }
        } catch (_) {
          // Ignore notification errors
        }
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Save ride as draft
  Future<String> saveDraft(RideModel ride) async {
    try {
      final data = ride.toJson();
      data['isDraft'] = true;
      data['status'] = 'draft';
      data['startGeo'] = GeoPoint(ride.departureLat, ride.departureLng);
      data['endGeo'] = GeoPoint(ride.destinationLat, ride.destinationLng);

      if (ride.id.isNotEmpty) {
        // Update existing draft
        await _firestore.collection('rides').doc(ride.id).update(data);
        return ride.id;
      } else {
        // Create new draft
        final docRef = await _firestore.collection('rides').add(data);
        await docRef.update({'id': docRef.id});
        return docRef.id;
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Check for overlapping rides for a driver
  Future<List<RideModel>> checkOverlappingRides({
    required String driverId,
    required DateTime departureDate,
    required TimeOfDay departureTime,
    DateTime? returnDate,
    TimeOfDay? returnTime,
    String? excludeRideId, // Exclude current ride when updating
  }) async {
    try {
      // Get all active rides for this driver
      final snapshot = await _firestore
          .collection('rides')
          .where('driverId', isEqualTo: driverId)
          .where('status', isEqualTo: 'active')
          .get();

      final rides = snapshot.docs
          .map((doc) => RideModel.fromJson(doc.data()))
          .where((ride) {
            // Exclude the ride being updated
            if (excludeRideId != null && ride.id == excludeRideId) return false;
            // Exclude expired rides
            if (_isRideExpired(ride)) return false;
            return true;
          })
          .toList();

      final List<RideModel> overlapping = [];

      // Combine date and time for departure
      final departureDateTime = DateTime(
        departureDate.year,
        departureDate.month,
        departureDate.day,
        departureTime.hour,
        departureTime.minute,
      );

      DateTime? returnDateTime;
      if (returnDate != null && returnTime != null) {
        returnDateTime = DateTime(
          returnDate.year,
          returnDate.month,
          returnDate.day,
          returnTime.hour,
          returnTime.minute,
        );
      }

      for (final ride in rides) {
        // Parse ride time
        final rideTimeParts = ride.time.split(':');
        final rideHour = int.tryParse(rideTimeParts[0]) ?? 0;
        final rideMinute = int.tryParse(rideTimeParts[1].split(' ')[0]) ?? 0;
        final rideDateTime = DateTime(
          ride.date.year,
          ride.date.month,
          ride.date.day,
          rideHour,
          rideMinute,
        );

        // Check if departure overlaps (within 2 hours window)
        final timeDiff = (departureDateTime
            .difference(rideDateTime)
            .abs()
            .inMinutes);
        if (timeDiff < 120) {
          overlapping.add(ride);
          continue;
        }

        // Check return trip overlap if applicable
        if (returnDateTime != null) {
          final returnTimeDiff = (returnDateTime
              .difference(rideDateTime)
              .abs()
              .inMinutes);
          if (returnTimeDiff < 120) {
            overlapping.add(ride);
            continue;
          }
        }

        // Check if ride has return trip that overlaps
        if (ride.isRoundTrip &&
            ride.returnDate != null &&
            ride.returnTime != null) {
          final rideReturnTimeParts = ride.returnTime!.split(':');
          final rideReturnHour = int.tryParse(rideReturnTimeParts[0]) ?? 0;
          final rideReturnMinute =
              int.tryParse(rideReturnTimeParts[1].split(' ')[0]) ?? 0;
          final rideReturnDateTime = DateTime(
            ride.returnDate!.year,
            ride.returnDate!.month,
            ride.returnDate!.day,
            rideReturnHour,
            rideReturnMinute,
          );

          final returnOverlap =
              (departureDateTime
                  .difference(rideReturnDateTime)
                  .abs()
                  .inMinutes) <
              120;
          if (returnOverlap) {
            overlapping.add(ride);
            continue;
          }

          if (returnDateTime != null) {
            final returnReturnOverlap =
                (returnDateTime
                    .difference(rideReturnDateTime)
                    .abs()
                    .inMinutes) <
                120;
            if (returnReturnOverlap) {
              overlapping.add(ride);
            }
          }
        }
      }

      return overlapping;
    } catch (e) {
      rethrow;
    }
  }

  /// Get draft rides for a driver
  Stream<List<RideModel>> getDriverDrafts(String driverId) {
    return _firestore
        .collection('rides')
        .where('driverId', isEqualTo: driverId)
        .where('isDraft', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => RideModel.fromJson(doc.data()))
              .toList();
          list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return list;
        });
  }

  /// Parse time string (e.g., "8:30 PM", "14:30", "2:30 PM") and combine with date
  DateTime _parseDepartureDateTime(RideModel ride) {
    try {
      final timeStr = ride.time.trim();
      int hour = 0;
      int minute = 0;

      // Handle formats like "8:30 PM", "2:30 AM"
      if (timeStr.toLowerCase().contains('pm') ||
          timeStr.toLowerCase().contains('am')) {
        final parts = timeStr.split(':');
        if (parts.length >= 2) {
          hour = int.tryParse(parts[0].trim()) ?? 0;
          final minutePart = parts[1].trim().toLowerCase();
          final minuteStr = minutePart.replaceAll(RegExp(r'[^0-9]'), '');
          minute = int.tryParse(minuteStr) ?? 0;

          if (minutePart.contains('pm') && hour < 12) {
            hour += 12;
          } else if (minutePart.contains('am') && hour == 12) {
            hour = 0;
          }
        }
      } else {
        // Handle 24-hour format like "14:30"
        final parts = timeStr.split(':');
        if (parts.length >= 2) {
          hour = int.tryParse(parts[0].trim()) ?? 0;
          minute = int.tryParse(parts[1].trim().split(' ')[0]) ?? 0;
        }
      }

      return DateTime(
        ride.date.year,
        ride.date.month,
        ride.date.day,
        hour,
        minute,
      );
    } catch (e) {
      // Fallback to date only if parsing fails
      return ride.date;
    }
  }

  /// Check if a ride has expired (departure time has passed)
  bool _isRideExpired(RideModel ride) {
    final departureDateTime = _parseDepartureDateTime(ride);
    final now = DateTime.now();
    return departureDateTime.isBefore(now);
  }

  /// Check if a location matches a stop in the ride with booking permission
  /// Returns the stop index if found and booking is allowed, -1 otherwise
  /// Source and destination are always considered enabled (index -2 for source, -3 for destination)
  /// City offerings are checked with index -4, -5, etc. (negative indices to distinguish from intermediate stops)
  int _findBookingEnabledStop(
    RideModel ride,
    String locationName,
    double? lat,
    double? lng,
  ) {
    final locationNorm = locationName.trim().toLowerCase();

    // Check source (always enabled)
    if (ride.departureCity.trim().toLowerCase() == locationNorm ||
        ride.departureAddress.trim().toLowerCase().contains(locationNorm)) {
      return -2; // Source index
    }

    // Check destination (always enabled)
    if (ride.destinationCity.trim().toLowerCase() == locationNorm ||
        ride.destinationAddress.trim().toLowerCase().contains(locationNorm)) {
      return -3; // Destination index
    }

    // Check city offerings (only if driver offers rides from/to this city)
    if (ride.cityOfferings.isNotEmpty) {
      final sortedCities = List.from(ride.cityOfferings)
        ..sort((a, b) => a.order.compareTo(b.order));

      for (int i = 0; i < sortedCities.length; i++) {
        final city = sortedCities[i];
        if (!city.driverOffersRide)
          continue; // Skip cities where driver doesn't offer rides

        // Check by city name or address
        if (city.cityName.trim().toLowerCase() == locationNorm ||
            city.address.trim().toLowerCase().contains(locationNorm)) {
          return -4 -
              i; // Use negative indices starting from -4 to distinguish from source/dest
        }

        // If coordinates provided, check proximity (within 10km for cities)
        if (lat != null && lng != null) {
          final distanceKm = haversineKm(
            lat1: city.lat,
            lon1: city.lng,
            lat2: lat,
            lon2: lng,
          );
          if (distanceKm <= 10.0) {
            return -4 - i;
          }
        }
      }
    }

    // Check intermediate stops (only if booking is allowed)
    final sortedStops = List<IntermediateStop>.from(ride.intermediateStops)
      ..sort((a, b) => a.order.compareTo(b.order));

    for (int i = 0; i < sortedStops.length; i++) {
      final stop = sortedStops[i];
      if (!stop.bookingAllowed) continue; // Skip stops with booking disabled

      // Check by address/city name
      if (stop.address.trim().toLowerCase().contains(locationNorm)) {
        return i; // Return index in sorted stops list
      }

      // If coordinates provided, check proximity (within 5km)
      if (lat != null && lng != null) {
        final distanceKm = haversineKm(
          lat1: stop.lat,
          lon1: stop.lng,
          lat2: lat,
          lon2: lng,
        );
        if (distanceKm <= 5.0) {
          return i;
        }
      }
    }

    return -1; // Not found or booking not allowed
  }

  /// Check if a segment between two locations is valid for booking
  /// Returns true if both locations are enabled and in correct order
  bool _isValidBookingSegment(
    RideModel ride,
    String fromName,
    String toName,
    double? fromLat,
    double? fromLng,
    double? toLat,
    double? toLng,
  ) {
    final fromIndex = _findBookingEnabledStop(ride, fromName, fromLat, fromLng);
    final toIndex = _findBookingEnabledStop(ride, toName, toLat, toLng);

    // Both locations must be found and enabled
    if (fromIndex == -1 || toIndex == -1) return false;

    // Source and destination are always enabled
    // Source index: -2, Destination index: -3
    // Intermediate stops: 0, 1, 2, ... (sorted by order)

    // If both are source/destination, check order
    if (fromIndex == -2 && toIndex == -3) {
      return true; // Source to destination is always valid
    }

    // If from is source, to can be any enabled stop, city offering, or destination
    if (fromIndex == -2) {
      return true; // Source to any enabled stop/city is valid
    }

    // If to is destination, from can be source, any enabled stop, or city offering before it
    if (toIndex == -3) {
      if (fromIndex == -2) return true; // Source to destination
      // Check if from is an intermediate stop (fromIndex >= 0) or city offering (fromIndex <= -4)
      return fromIndex >= 0 || fromIndex <= -4;
    }

    // Handle city offerings (negative indices <= -4)
    if (fromIndex <= -4 || toIndex <= -4) {
      // Get sorted city offerings
      final sortedCities = List.from(ride.cityOfferings)
        ..sort((a, b) => a.order.compareTo(b.order));

      // Convert negative indices to city offering indices
      final fromCityIndex = fromIndex <= -4 ? (-fromIndex - 4) : -1;
      final toCityIndex = toIndex <= -4 ? (-toIndex - 4) : -1;

      // If both are city offerings, check order
      if (fromCityIndex >= 0 &&
          toCityIndex >= 0 &&
          fromCityIndex < sortedCities.length &&
          toCityIndex < sortedCities.length) {
        final fromCity = sortedCities[fromCityIndex];
        final toCity = sortedCities[toCityIndex];
        return fromCity.order < toCity.order; // Must be in correct order
      }

      // If from is city offering and to is destination, valid
      if (fromCityIndex >= 0 && toIndex == -3) {
        return true;
      }

      // If from is source and to is city offering, valid
      if (fromIndex == -2 && toCityIndex >= 0) {
        return true;
      }

      // If from is intermediate stop and to is city offering, check order
      if (fromIndex >= 0 && toCityIndex >= 0) {
        final sortedStops = List<IntermediateStop>.from(ride.intermediateStops)
          ..sort((a, b) => a.order.compareTo(b.order));
        if (fromIndex < sortedStops.length &&
            toCityIndex < sortedCities.length) {
          final stop = sortedStops[fromIndex];
          final city = sortedCities[toCityIndex];
          // Check if stop comes before city in route order
          // This is approximate - you may need to refine based on distanceFromStart
          return stop.order < city.order ||
              (stop.order == city.order &&
                  stop.segmentDistanceKm < city.distanceFromStart);
        }
      }

      // If from is city offering and to is intermediate stop, check order
      if (fromCityIndex >= 0 && toIndex >= 0) {
        final sortedStops = List<IntermediateStop>.from(ride.intermediateStops)
          ..sort((a, b) => a.order.compareTo(b.order));
        if (fromCityIndex < sortedCities.length &&
            toIndex < sortedStops.length) {
          final city = sortedCities[fromCityIndex];
          final stop = sortedStops[toIndex];
          return city.order < stop.order ||
              (city.order == stop.order &&
                  city.distanceFromStart < stop.segmentDistanceKm);
        }
      }
    }

    // Both are intermediate stops - check order
    if (fromIndex >= 0 && toIndex >= 0) {
      final sortedStops = List<IntermediateStop>.from(ride.intermediateStops)
        ..sort((a, b) => a.order.compareTo(b.order));
      if (fromIndex < sortedStops.length && toIndex < sortedStops.length) {
        final fromStop = sortedStops[fromIndex];
        final toStop = sortedStops[toIndex];
        return fromStop.order < toStop.order; // Must be in correct order
      }
    }

    // From intermediate stop to destination
    if (fromIndex >= 0 && toIndex == -3) {
      return true;
    }

    return false;
  }

  /// Calculate segment distance and price for a booking segment
  /// Returns a map with 'distanceKm' and 'pricePerSeat', or null if invalid
  Map<String, double>? _calculateSegmentDistanceAndPrice(
    RideModel ride,
    String fromName,
    String toName,
    double? fromLat,
    double? fromLng,
    double? toLat,
    double? toLng,
  ) {
    if (!_isValidBookingSegment(
      ride,
      fromName,
      toName,
      fromLat,
      fromLng,
      toLat,
      toLng,
    )) {
      return null;
    }

    final fromIndex = _findBookingEnabledStop(ride, fromName, fromLat, fromLng);
    final toIndex = _findBookingEnabledStop(ride, toName, toLat, toLng);

    final sortedStops = List<IntermediateStop>.from(ride.intermediateStops)
      ..sort((a, b) => a.order.compareTo(b.order));

    double totalDistanceKm = 0.0;

    // Source to destination (direct route)
    if (fromIndex == -2 && toIndex == -3) {
      totalDistanceKm = ride.routeDistanceKm > 0
          ? ride.routeDistanceKm
          : haversineKm(
              lat1: ride.departureLat,
              lon1: ride.departureLng,
              lat2: ride.destinationLat,
              lon2: ride.destinationLng,
            );
    }
    // Source to intermediate stop
    else if (fromIndex == -2 && toIndex >= 0) {
      // Sum distances from source to this stop
      // Each stop's segmentDistanceKm is the distance from previous point to this stop
      for (int i = 0; i <= toIndex; i++) {
        totalDistanceKm += sortedStops[i].segmentDistanceKm;
      }
    }
    // Intermediate stop to destination
    else if (fromIndex >= 0 && toIndex == -3) {
      // Sum distances from this stop to destination
      // segmentDistanceKm[i] is distance from previous point to stop i
      // So from stop i to destination, we need:
      // - If i is not the last stop: segments from i+1 to last, then final segment
      // - If i is the last stop: just the final segment

      if (fromIndex < sortedStops.length - 1) {
        // Not the last stop: sum segments from next stop to last stop
        for (int i = fromIndex + 1; i < sortedStops.length; i++) {
          totalDistanceKm += sortedStops[i].segmentDistanceKm;
        }
      }

      // Add final segment (last stop to destination)
      // Calculate from total route distance
      if (ride.routeDistanceKm > 0) {
        double sumAllIntermediateSegments = 0.0;
        for (final stop in sortedStops) {
          sumAllIntermediateSegments += stop.segmentDistanceKm;
        }
        final finalSegment = ride.routeDistanceKm - sumAllIntermediateSegments;
        if (finalSegment > 0) {
          totalDistanceKm += finalSegment;
        } else {
          // Fallback: use haversine for final segment
          if (sortedStops.isNotEmpty) {
            final lastStop = sortedStops.last;
            totalDistanceKm += haversineKm(
              lat1: lastStop.lat,
              lon1: lastStop.lng,
              lat2: ride.destinationLat,
              lon2: ride.destinationLng,
            );
          }
        }
      } else {
        // Fallback: use haversine for final segment
        if (sortedStops.isNotEmpty) {
          final lastStop = sortedStops.last;
          totalDistanceKm += haversineKm(
            lat1: lastStop.lat,
            lon1: lastStop.lng,
            lat2: ride.destinationLat,
            lon2: ride.destinationLng,
          );
        }
      }
    }
    // Intermediate stop to intermediate stop
    else if (fromIndex >= 0 && toIndex >= 0) {
      // Sum distances between these stops
      // segmentDistanceKm[i] is distance from previous point to stop i
      // So to go from stop i to stop j, we need segments i+1 to j
      for (int i = fromIndex + 1; i <= toIndex; i++) {
        totalDistanceKm += sortedStops[i].segmentDistanceKm;
      }
    }

    // If we couldn't calculate from segments, use haversine as fallback
    if (totalDistanceKm <= 0) {
      if (fromLat != null &&
          fromLng != null &&
          toLat != null &&
          toLng != null) {
        totalDistanceKm = haversineKm(
          lat1: fromLat,
          lon1: fromLng,
          lat2: toLat,
          lon2: toLng,
        );
      } else {
        return null;
      }
    }

    final pricePerSeat = computeSuggestedPricePerSeat(
      distanceKm: totalDistanceKm,
      seats: ride.availableSeats,
    );

    return {'distanceKm': totalDistanceKm, 'pricePerSeat': pricePerSeat};
  }

  /// Mark expired rides owned by the current driver as 'expired'.
  Future<int> markExpiredRides({required String driverId}) async {
    if (driverId.isEmpty) return 0;
    try {
      final now = DateTime.now();
      final snapshot = await _firestore
          .collection('rides')
          .where('driverId', isEqualTo: driverId)
          .where('status', isEqualTo: 'active')
          .get();

      int expiredCount = 0;
      final batch = _firestore.batch();
      int batchCount = 0;

      for (final doc in snapshot.docs) {
        try {
          final ride = RideModel.fromJson(doc.data());
          if (_isRideExpired(ride)) {
            batch.update(doc.reference, {
              'status': 'expired',
              'updatedAt': Timestamp.now(),
            });
            batchCount++;
            expiredCount++;

            if (batchCount >= 500) {
              await batch.commit();
              batchCount = 0;
            }
          }
        } catch (_) {
          continue;
        }
      }

      if (batchCount > 0) {
        await batch.commit();
      }
      return expiredCount;
    } catch (_) {
      return 0;
    }
  }

  /// Start periodic expiration check (runs every 5 minutes) for a driver.
  void startExpirationCheck(String driverId) {
    if (driverId.isEmpty) return;
    _expirationCheckTimer?.cancel();
    _expirationCheckTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => markExpiredRides(driverId: driverId),
    );
    markExpiredRides(driverId: driverId);
  }

  /// Stop periodic expiration check
  void stopExpirationCheck() {
    _expirationCheckTimer?.cancel();
    _expirationCheckTimer = null;
  }

  /// Cleanup expired rides - call this on app start
  Future<void> cleanupExpiredRides(String driverId) async {
    if (driverId.isEmpty) return;
    await markExpiredRides(driverId: driverId);
  }

  /// Get past trips (expired/completed rides) for a driver
  Stream<List<RideModel>> getDriverPastTrips(String driverId) {
    return _firestore
        .collection('rides')
        .where('driverId', isEqualTo: driverId)
        .where('status', whereIn: ['expired', 'completed', 'cancelled'])
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => RideModel.fromJson(doc.data()))
              .toList();
          list.sort((a, b) => b.date.compareTo(a.date));
          return list;
        });
  }

  /// Get past trips (expired/completed rides) for a passenger
  /// This gets rides where the passenger has a booking
  Stream<List<RideModel>> getPassengerPastTrips(String passengerId) {
    return _firestore
        .collection('bookings')
        .where('passengerId', isEqualTo: passengerId)
        .snapshots()
        .asyncMap((bookingsSnapshot) async {
          try {
            final rideIds = bookingsSnapshot.docs
                .map((doc) => doc.data()['rideId'] as String?)
                .whereType<String>()
                .toSet()
                .toList();

            if (rideIds.isEmpty) {
              return <RideModel>[];
            }

            // Get rides in batches (Firestore 'in' query limit is 10)
            final List<RideModel> allRides = [];
            for (int i = 0; i < rideIds.length; i += 10) {
              final batch = rideIds.skip(i).take(10).toList();
              final ridesSnapshot = await _firestore
                  .collection('rides')
                  .where(FieldPath.documentId, whereIn: batch)
                  .where(
                    'status',
                    whereIn: ['expired', 'completed', 'cancelled'],
                  )
                  .get();

              final rides = ridesSnapshot.docs
                  .map((doc) => RideModel.fromJson(doc.data()))
                  .toList();
              allRides.addAll(rides);
            }

            allRides.sort((a, b) => b.date.compareTo(a.date));
            return allRides;
          } catch (e) {
            return <RideModel>[];
          }
        });
  }
}
