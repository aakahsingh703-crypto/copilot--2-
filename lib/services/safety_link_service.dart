import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/models/safety_link_model.dart';
import 'package:copilot/services/auth_service.dart';
import 'package:copilot/services/ride_service.dart';
import 'package:copilot/models/ride_model.dart';

class SafetyLinkService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService;
  final RideService _rideService;

  SafetyLinkService({AuthService? authService, RideService? rideService})
    : _authService = authService ?? AuthService(),
      _rideService = rideService ?? RideService();

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('safety_links');

  CollectionReference<Map<String, dynamic>> get _publicCollection =>
      _firestore.collection('safety_links_public');

  /// Generate a unique share token
  String _generateShareToken() {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(
        32,
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  }

  /// Get or create a permanent safety link for the user
  Future<SafetyLinkModel> getOrCreateSafetyLink() async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    // Check if user already has a safety link
    final existing = await _collection
        .where('user_id', isEqualTo: user.uid)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      return SafetyLinkModel.fromJson(existing.docs.first.data());
    }

    // Create new safety link
    final shareToken = _generateShareToken();
    final safetyLink = SafetyLinkModel(
      id: '',
      userId: user.uid,
      rideId: '', // Will be updated when user starts a ride
      shareToken: shareToken,
      isActive: false,
      createdAt: DateTime.now(),
    );

    final docRef = await _collection.add(safetyLink.toJson());
    await docRef.update({'id': docRef.id});
    final persisted = safetyLink.copyWith(id: docRef.id);
    await _syncPublicLink(persisted);

    return persisted;
  }

  /// Get safety link for current user
  Future<SafetyLinkModel?> getSafetyLink() async {
    final user = _authService.currentUser;
    if (user == null) return null;

    try {
      final snapshot = await _collection
          .where('user_id', isEqualTo: user.uid)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return SafetyLinkModel.fromJson(snapshot.docs.first.data());
    } catch (_) {
      return null;
    }
  }

  /// Get safety link by share token (for public access)
  Future<SafetyLinkModel?> getSafetyLinkByToken(String shareToken) async {
    try {
      SafetyLinkModel? link;
      final publicDoc = await _publicCollection.doc(shareToken).get();
      if (publicDoc.exists) {
        final linkId = publicDoc.data()?['link_id']?.toString();
        if (linkId != null && linkId.isNotEmpty) {
          final linkDoc = await _collection.doc(linkId).get();
          if (linkDoc.exists) {
            link = SafetyLinkModel.fromJson(linkDoc.data()!);
          }
        }
      }

      if (link == null) {
        final snapshot = await _collection
            .where('share_token', isEqualTo: shareToken)
            .limit(1)
            .get();
        if (snapshot.docs.isEmpty) return null;
        link = SafetyLinkModel.fromJson(snapshot.docs.first.data());
        await _syncPublicLink(link);
      }

      // Check if link is expired
      if (link.expiresAt != null && link.expiresAt!.isBefore(DateTime.now())) {
        return null;
      }

      // Update access count and last accessed time
      final now = Timestamp.now();
      await _collection.doc(link.id).update({
        'access_count': FieldValue.increment(1),
        'last_accessed_at': now,
      });
      await _publicCollection.doc(link.shareToken).set({
        'access_count': FieldValue.increment(1),
        'last_accessed_at': now,
        'updated_at': now,
        'ride_id': link.rideId,
        'is_active': link.isActive,
      }, SetOptions(merge: true));

      return link;
    } catch (_) {
      return null;
    }
  }

  /// Activate safety link for an active ride
  Future<void> activateSafetyLink(String rideId) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final link = await getSafetyLink();
    if (link == null) {
      // Create new link if it doesn't exist
      await getOrCreateSafetyLink();
      return;
    }

    final now = Timestamp.now();
    await _collection.doc(link.id).update({
      'ride_id': rideId,
      'is_active': true,
      'updated_at': now,
    });
    await _publicCollection.doc(link.shareToken).set({
      'ride_id': rideId,
      'is_active': true,
      'updated_at': now,
    }, SetOptions(merge: true));
  }

  /// Deactivate safety link when ride ends
  Future<void> deactivateSafetyLink() async {
    final user = _authService.currentUser;
    if (user == null) return;

    final link = await getSafetyLink();
    if (link == null) return;

    final now = Timestamp.now();
    await _collection.doc(link.id).update({
      'ride_id': '',
      'is_active': false,
      'updated_at': now,
    });
    await _publicCollection.doc(link.shareToken).set({
      'ride_id': '',
      'is_active': false,
      'updated_at': now,
    }, SetOptions(merge: true));
  }

  /// Update safety link with sharing information
  Future<void> updateSafetyLinkSharing({
    String? sharedWithUserId,
    String? sharedWithPhone,
    String? sharedWithEmail,
  }) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final link = await getSafetyLink();
    if (link == null) {
      await getOrCreateSafetyLink();
      return;
    }

    final updates = <String, dynamic>{};

    if (sharedWithUserId != null) {
      updates['shared_with_user_id'] = sharedWithUserId;
    }
    if (sharedWithPhone != null) {
      updates['shared_with_phone'] = sharedWithPhone;
    }
    if (sharedWithEmail != null) {
      updates['shared_with_email'] = sharedWithEmail;
    }

    if (updates.isNotEmpty) {
      updates['updated_at'] = Timestamp.now();
      await _collection.doc(link.id).update(updates);
    }
  }

  /// Get ride details for safety link (public access)
  Future<Map<String, dynamic>?> getRideDetailsForSafetyLink(
    String shareToken,
  ) async {
    final link = await getSafetyLinkByToken(shareToken);
    if (link == null || !link.isActive || link.rideId.isEmpty) {
      return null;
    }

    try {
      final ride = await _rideService.getRideById(link.rideId);
      if (ride == null) return null;

      // Get user profile
      final userDoc = await _firestore
          .collection('users')
          .doc(link.userId)
          .get();
      final userData = userDoc.data();

      // Determine if user is driver or passenger
      final isDriver = ride.driverId == link.userId;
      final role = isDriver ? 'driver' : 'passenger';

      return {
        'ride': {
          'id': ride.id,
          'departureCity': ride.departureCity,
          'destinationCity': ride.destinationCity,
          'departureAddress': ride.departureAddress,
          'destinationAddress': ride.destinationAddress,
          'date': ride.date.toIso8601String(),
          'time': ride.time,
          'departureLat': ride.departureLat,
          'departureLng': ride.departureLng,
          'destinationLat': ride.destinationLat,
          'destinationLng': ride.destinationLng,
        },
        'user': {
          'id': link.userId,
          'name': userData?['name'] ?? 'User',
          'photo': userData?['photoUrl'] ?? '',
          'phone': userData?['phone'] ?? '',
        },
        'role': role,
        'isActive': link.isActive,
        'lastUpdated': DateTime.now().toIso8601String(),
      };
    } catch (_) {
      return null;
    }
  }

  /// Get live location for safety link (if available)
  Future<Map<String, dynamic>?> getLiveLocationForSafetyLink(
    String shareToken,
  ) async {
    final link = await getSafetyLinkByToken(shareToken);
    if (link == null || !link.isActive || link.rideId.isEmpty) {
      return null;
    }

    try {
      final liveLocationDoc = await _firestore
          .collection('live_locations')
          .doc(link.rideId)
          .get();
      if (!liveLocationDoc.exists) return null;

      final liveData = liveLocationDoc.data()!;
      final coordinates = liveData['coordinates'] as GeoPoint?;

      if (coordinates == null) return null;

      return {
        'latitude': coordinates.latitude,
        'longitude': coordinates.longitude,
        'timestamp': liveData['timestamp']?.toString(),
        'isSharingActive': liveData['is_sharing_active'] ?? false,
      };
    } catch (_) {
      return null;
    }
  }

  Future<void> _syncPublicLink(
    SafetyLinkModel link, {
    Map<String, dynamic>? overrides,
  }) async {
    final data = <String, dynamic>{
      'share_token': link.shareToken,
      'link_id': link.id,
      'user_id': link.userId,
      'ride_id': link.rideId,
      'is_active': link.isActive,
      'created_at': Timestamp.fromDate(link.createdAt),
      'updated_at': Timestamp.now(),
      'access_count': link.accessCount,
    };
    if (link.expiresAt != null) {
      data['expires_at'] = Timestamp.fromDate(link.expiresAt!);
    }
    if (link.lastAccessedAt != null) {
      data['last_accessed_at'] = Timestamp.fromDate(link.lastAccessedAt!);
    }
    if (overrides != null) {
      data.addAll(overrides);
    }
    await _publicCollection.doc(link.shareToken).set(
          data,
          SetOptions(merge: true),
        );
  }
}
