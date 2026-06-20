import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/models/user_model.dart';
import 'package:copilot/models/vehicle_model.dart';
import 'package:copilot/services/auth_service.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class ProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final AuthService _authService;

  ProfileService({AuthService? authService})
    : _authService = authService ?? AuthService();

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get _vehiclesCollection =>
      _firestore.collection('vehicles');

  /// Update user profile
  Future<void> updateProfile({
    String? name,
    String? city,
    String? bio,
    String? smokingPreference,
    String? musicPreference,
    bool? womenOnly,
    List<String>? preferredLanguages,
    File? photoFile,
  }) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final updates = <String, dynamic>{'updatedAt': Timestamp.now()};

    if (name != null) updates['name'] = name;
    if (city != null) updates['city'] = city;
    if (bio != null) updates['bio'] = bio;
    if (smokingPreference != null)
      updates['smokingPreference'] = smokingPreference;
    if (musicPreference != null) updates['musicPreference'] = musicPreference;
    if (womenOnly != null) updates['womenOnly'] = womenOnly;
    if (preferredLanguages != null)
      updates['preferredLanguages'] = preferredLanguages;

    // Upload photo if provided
    if (photoFile != null) {
      final photoUrl = await _uploadProfilePhoto(photoFile, user.uid);
      updates['photoUrl'] = photoUrl;
    }

    await _usersCollection.doc(user.uid).update(updates);

    // Recalculate profile completion
    await _updateProfileCompletion(user.uid);
  }

  /// Upload profile photo
  Future<String> _uploadProfilePhoto(File photoFile, String userId) async {
    final ref = _storage.ref().child(
      'profiles/$userId/${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await ref.putFile(photoFile);
    return await ref.getDownloadURL();
  }

  /// Calculate and update profile completion percentage
  Future<void> _updateProfileCompletion(String userId) async {
    final userDoc = await _usersCollection.doc(userId).get();
    if (!userDoc.exists) return;

    final user = UserModel.fromJson(userDoc.data()!);
    int completedFields = 0;
    int totalFields = 12; // Total number of profile fields

    if (user.name.isNotEmpty) completedFields++;
    if (user.photoUrl.isNotEmpty) completedFields++;
    if (user.email.isNotEmpty) completedFields++;
    if (user.phone.isNotEmpty) completedFields++;
    if (user.city != null && user.city!.isNotEmpty) completedFields++;
    if (user.bio != null && user.bio!.isNotEmpty) completedFields++;
    if (user.dateOfBirth != null) completedFields++;
    if (user.smokingPreference != null) completedFields++;
    if (user.musicPreference != null) completedFields++;
    if (user.preferredLanguages.isNotEmpty) completedFields++;
    if (user.isIdVerified) completedFields++;
    if (user.isDrivingLicenseVerified) completedFields++;

    final percentage = (completedFields / totalFields * 100).clamp(0.0, 100.0);

    await _usersCollection.doc(userId).update({
      'profileCompletionPercentage': percentage,
      'updatedAt': Timestamp.now(),
    });
  }

  /// Add vehicle
  Future<String> addVehicle({
    required String brand,
    required String model,
    required String color,
    required String registrationNumber,
    String? seatingLayout,
    List<File>? photoFiles,
    bool setAsDefault = false,
  }) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    // If setting as default, unset other default vehicles
    if (setAsDefault) {
      await _vehiclesCollection
          .where('user_id', isEqualTo: user.uid)
          .where('is_default', isEqualTo: true)
          .get()
          .then((snapshot) {
            for (final doc in snapshot.docs) {
              doc.reference.update({'is_default': false});
            }
          });
    }

    // Upload vehicle photos
    final photoUrls = <String>[];
    if (photoFiles != null) {
      for (final file in photoFiles) {
        final url = await _uploadVehiclePhoto(file, user.uid);
        photoUrls.add(url);
      }
    }

    final vehicleId = _vehiclesCollection.doc().id;
    final vehicle = VehicleModel(
      id: vehicleId,
      userId: user.uid,
      brand: brand,
      model: model,
      color: color,
      registrationNumber: registrationNumber,
      seatingLayout: seatingLayout,
      photoUrls: photoUrls,
      isDefault: setAsDefault,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await _vehiclesCollection.doc(vehicleId).set(vehicle.toJson());
    return vehicleId;
  }

  /// Upload vehicle photo
  Future<String> _uploadVehiclePhoto(File photoFile, String userId) async {
    final ref = _storage.ref().child(
      'vehicles/$userId/${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await ref.putFile(photoFile);
    return await ref.getDownloadURL();
  }

  /// Get user's vehicles
  Future<List<VehicleModel>> getUserVehicles(String userId) async {
    final snapshot = await _vehiclesCollection
        .where('user_id', isEqualTo: userId)
        .get();

    return snapshot.docs
        .map((doc) => VehicleModel.fromJson(doc.data()))
        .toList();
  }

  /// Update vehicle
  Future<void> updateVehicle({
    required String vehicleId,
    String? brand,
    String? model,
    String? color,
    String? registrationNumber,
    String? seatingLayout,
    List<File>? photoFiles,
    bool? setAsDefault,
  }) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final updates = <String, dynamic>{'updated_at': Timestamp.now()};

    if (brand != null) updates['brand'] = brand;
    if (model != null) updates['model'] = model;
    if (color != null) updates['color'] = color;
    if (registrationNumber != null)
      updates['registration_number'] = registrationNumber;
    if (seatingLayout != null) updates['seating_layout'] = seatingLayout;

    if (setAsDefault == true) {
      // Unset other default vehicles
      await _vehiclesCollection
          .where('user_id', isEqualTo: user.uid)
          .where('is_default', isEqualTo: true)
          .get()
          .then((snapshot) {
            for (final doc in snapshot.docs) {
              if (doc.id != vehicleId) {
                doc.reference.update({'is_default': false});
              }
            }
          });
      updates['is_default'] = true;
    }

    if (photoFiles != null && photoFiles.isNotEmpty) {
      final photoUrls = <String>[];
      for (final file in photoFiles) {
        final url = await _uploadVehiclePhoto(file, user.uid);
        photoUrls.add(url);
      }
      updates['photo_urls'] = photoUrls;
    }

    await _vehiclesCollection.doc(vehicleId).update(updates);
  }

  /// Delete vehicle
  Future<void> deleteVehicle(String vehicleId) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final vehicleDoc = await _vehiclesCollection.doc(vehicleId).get();
    if (!vehicleDoc.exists) throw Exception('Vehicle not found');

    final vehicle = VehicleModel.fromJson(vehicleDoc.data()!);
    if (vehicle.userId != user.uid) {
      throw Exception('Unauthorized');
    }

    await _vehiclesCollection.doc(vehicleId).delete();
  }

  /// Update privacy settings
  Future<void> updatePrivacySettings(Map<String, bool> privacySettings) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    await _usersCollection.doc(user.uid).update({
      'privacySettings': privacySettings,
      'updatedAt': Timestamp.now(),
    });
  }

  /// Get default vehicle for user
  Future<VehicleModel?> getDefaultVehicle(String userId) async {
    final snapshot = await _vehiclesCollection
        .where('user_id', isEqualTo: userId)
        .where('is_default', isEqualTo: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;

    return VehicleModel.fromJson(snapshot.docs.first.data());
  }
}
