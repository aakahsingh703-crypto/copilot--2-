import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/models/verification_model.dart';
import 'package:copilot/services/auth_service.dart';
import 'package:copilot/services/notification_service.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class VerificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final AuthService _authService;
  final NotificationService _notificationService;
  final ImagePicker _imagePicker = ImagePicker();

  VerificationService({
    AuthService? authService,
    NotificationService? notificationService,
  }) : _authService = authService ?? AuthService(),
       _notificationService = notificationService ?? NotificationService();

  CollectionReference<Map<String, dynamic>> get _verificationsCollection =>
      _firestore.collection('verifications');

  /// Upload government ID for verification
  Future<String> uploadGovernmentId(File idImage) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    // Upload to Firebase Storage
    final ref = _storage.ref().child(
      'verifications/${user.uid}/government_id_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await ref.putFile(idImage);

    final downloadUrl = await ref.getDownloadURL();

    // Create verification record
    final verificationId = _verificationsCollection.doc().id;
    final verification = VerificationModel(
      id: verificationId,
      userId: user.uid,
      type: VerificationType.governmentId,
      status: VerificationStatus.pending,
      documentUrl: downloadUrl,
      submittedAt: DateTime.now(),
    );

    await _verificationsCollection
        .doc(verificationId)
        .set(verification.toJson());

    // Trigger OCR and name matching
    await _processDocumentVerification(verificationId, downloadUrl);

    return verificationId;
  }

  /// Upload selfie for face matching
  Future<String> uploadSelfie(
    File selfieImage, {
    required String idVerificationId,
  }) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    // Upload to Firebase Storage
    final ref = _storage.ref().child(
      'verifications/${user.uid}/selfie_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await ref.putFile(selfieImage);

    final downloadUrl = await ref.getDownloadURL();

    // Create verification record
    final verificationId = _verificationsCollection.doc().id;
    final verification = VerificationModel(
      id: verificationId,
      userId: user.uid,
      type: VerificationType.selfie,
      status: VerificationStatus.verifying,
      selfieUrl: downloadUrl,
      submittedAt: DateTime.now(),
      metadata: {'id_verification_id': idVerificationId},
    );

    await _verificationsCollection
        .doc(verificationId)
        .set(verification.toJson());

    // Trigger face matching and liveness detection
    await _processSelfieVerification(
      verificationId,
      idVerificationId,
      downloadUrl,
    );

    return verificationId;
  }

  /// Process document verification (OCR + name matching)
  Future<void> _processDocumentVerification(
    String verificationId,
    String documentUrl,
  ) async {
    try {
      // Update status to verifying
      await _verificationsCollection.doc(verificationId).update({
        'status': VerificationStatus.verifying.name,
      });

      // TODO: Integrate OCR service (e.g., Google Cloud Vision API, AWS Textract)
      // For now, placeholder implementation
      final extractedData = await _performOCR(documentUrl);
      final nameMatch = await _checkNameMatch(extractedData);

      // Update verification with extracted data
      await _verificationsCollection.doc(verificationId).update({
        'extracted_data': extractedData,
        'status': nameMatch
            ? VerificationStatus.verifying.name
            : VerificationStatus.rejected.name,
        'rejection_reason': nameMatch
            ? null
            : 'Name on ID does not match profile name',
      });

      if (nameMatch) {
        // Notify admin for manual review
        await _notifyAdminForReview(
          verificationId,
          VerificationType.governmentId,
        );
      }
    } catch (e) {
      await _verificationsCollection.doc(verificationId).update({
        'status': VerificationStatus.rejected.name,
        'rejection_reason': 'Error processing document: $e',
      });
    }
  }

  /// Process selfie verification (face matching + liveness)
  Future<void> _processSelfieVerification(
    String selfieVerificationId,
    String idVerificationId,
    String selfieUrl,
  ) async {
    try {
      // Get ID verification document
      final idVerificationDoc = await _verificationsCollection
          .doc(idVerificationId)
          .get();
      if (!idVerificationDoc.exists) {
        throw Exception('ID verification not found');
      }

      final idVerification = VerificationModel.fromJson(
        idVerificationDoc.data()!,
      );
      final idDocumentUrl = idVerification.documentUrl;
      if (idDocumentUrl == null) {
        throw Exception('ID document URL not found');
      }

      // TODO: Integrate face matching service (e.g., AWS Rekognition, Azure Face API)
      // TODO: Integrate liveness detection
      final faceMatchScore = await _performFaceMatching(
        idDocumentUrl,
        selfieUrl,
      );
      final livenessDetected = await _performLivenessDetection(selfieUrl);

      // Update verification
      await _verificationsCollection.doc(selfieVerificationId).update({
        'face_match_score': faceMatchScore,
        'liveness_detected': livenessDetected,
        'status':
            (faceMatchScore != null && faceMatchScore > 0.8 && livenessDetected)
            ? VerificationStatus.verifying.name
            : VerificationStatus.rejected.name,
        'rejection_reason':
            (faceMatchScore != null && faceMatchScore > 0.8 && livenessDetected)
            ? null
            : 'Face matching failed or liveness not detected',
      });

      if (faceMatchScore != null && faceMatchScore > 0.8 && livenessDetected) {
        // Notify admin for final review
        await _notifyAdminForReview(
          selfieVerificationId,
          VerificationType.selfie,
        );
      }
    } catch (e) {
      await _verificationsCollection.doc(selfieVerificationId).update({
        'status': VerificationStatus.rejected.name,
        'rejection_reason': 'Error processing selfie: $e',
      });
    }
  }

  /// Perform OCR on document (placeholder)
  Future<Map<String, dynamic>> _performOCR(String documentUrl) async {
    // TODO: Integrate actual OCR service
    // Example: Google Cloud Vision API, AWS Textract, Azure Computer Vision
    return {
      'name': '',
      'date_of_birth': '',
      'document_number': '',
      'expiry_date': '',
    };
  }

  /// Check if name on ID matches profile name
  Future<bool> _checkNameMatch(Map<String, dynamic> extractedData) async {
    final user = _authService.currentUser;
    if (user == null) return false;

    final userData = await _authService.getCurrentUserDataOnce();
    if (userData == null) return false;

    final extractedName = (extractedData['name'] ?? '')
        .toString()
        .toLowerCase();
    final profileName = userData.name.toLowerCase();

    // Simple name matching - in production, use fuzzy matching
    return extractedName.contains(profileName) ||
        profileName.contains(extractedName);
  }

  /// Perform face matching (placeholder)
  Future<double?> _performFaceMatching(
    String idImageUrl,
    String selfieUrl,
  ) async {
    // TODO: Integrate face matching service
    // Example: AWS Rekognition CompareFaces, Azure Face API Verify
    // Return confidence score (0.0 to 1.0)
    return 0.85; // Placeholder
  }

  /// Perform liveness detection (placeholder)
  Future<bool> _performLivenessDetection(String selfieUrl) async {
    // TODO: Integrate liveness detection
    // Example: AWS Rekognition DetectFaces with liveness, Azure Face API liveness
    return true; // Placeholder
  }

  /// Notify admin for manual review
  Future<void> _notifyAdminForReview(
    String verificationId,
    VerificationType type,
  ) async {
    await _firestore.collection('admin_alerts').add({
      'type': 'verification_review',
      'verification_id': verificationId,
      'verification_type': type.name,
      'timestamp': Timestamp.now(),
      'status': 'pending',
    });
  }

  /// Upload driving license
  Future<String> uploadDrivingLicense(File licenseImage) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final ref = _storage.ref().child(
      'verifications/${user.uid}/driving_license_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await ref.putFile(licenseImage);
    final downloadUrl = await ref.getDownloadURL();

    final verificationId = _verificationsCollection.doc().id;
    final verification = VerificationModel(
      id: verificationId,
      userId: user.uid,
      type: VerificationType.drivingLicense,
      status: VerificationStatus.pending,
      documentUrl: downloadUrl,
      submittedAt: DateTime.now(),
    );

    await _verificationsCollection
        .doc(verificationId)
        .set(verification.toJson());
    await _processLicenseVerification(verificationId, downloadUrl);

    return verificationId;
  }

  /// Process license verification (check expiry, authenticity)
  Future<void> _processLicenseVerification(
    String verificationId,
    String documentUrl,
  ) async {
    try {
      await _verificationsCollection.doc(verificationId).update({
        'status': VerificationStatus.verifying.name,
      });

      final extractedData = await _performOCR(documentUrl);
      final expiryDate = _parseExpiryDate(extractedData);
      final isValid = expiryDate == null || expiryDate.isAfter(DateTime.now());

      await _verificationsCollection.doc(verificationId).update({
        'extracted_data': extractedData,
        'expiry_date': expiryDate != null
            ? Timestamp.fromDate(expiryDate)
            : null,
        'status': isValid
            ? VerificationStatus.verifying.name
            : VerificationStatus.rejected.name,
        'rejection_reason': isValid ? null : 'License has expired',
      });

      if (isValid) {
        await _notifyAdminForReview(
          verificationId,
          VerificationType.drivingLicense,
        );
      }
    } catch (e) {
      await _verificationsCollection.doc(verificationId).update({
        'status': VerificationStatus.rejected.name,
        'rejection_reason': 'Error processing license: $e',
      });
    }
  }

  DateTime? _parseExpiryDate(Map<String, dynamic> extractedData) {
    final expiryStr = extractedData['expiry_date']?.toString();
    if (expiryStr == null || expiryStr.isEmpty) return null;
    return DateTime.tryParse(expiryStr);
  }

  /// Upload vehicle documents
  Future<String> uploadVehicleDocument(
    File documentImage,
    VerificationType type,
  ) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final ref = _storage.ref().child(
      'verifications/${user.uid}/${type.name}_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await ref.putFile(documentImage);
    final downloadUrl = await ref.getDownloadURL();

    final verificationId = _verificationsCollection.doc().id;
    final verification = VerificationModel(
      id: verificationId,
      userId: user.uid,
      type: type,
      status: VerificationStatus.pending,
      documentUrl: downloadUrl,
      submittedAt: DateTime.now(),
    );

    await _verificationsCollection
        .doc(verificationId)
        .set(verification.toJson());
    await _notifyAdminForReview(verificationId, type);

    return verificationId;
  }

  /// Get user's verification status
  Future<Map<VerificationType, VerificationStatus>> getUserVerificationStatus(
    String userId,
  ) async {
    final snapshot = await _verificationsCollection
        .where('user_id', isEqualTo: userId)
        .get();

    final statusMap = <VerificationType, VerificationStatus>{};

    for (final doc in snapshot.docs) {
      final verification = VerificationModel.fromJson(doc.data());
      // Keep only the latest status for each type
      if (!statusMap.containsKey(verification.type) ||
          verification.submittedAt.isAfter(
            statusMap[verification.type] == VerificationStatus.approved
                ? DateTime(1970)
                : DateTime.now(),
          )) {
        statusMap[verification.type] = verification.status;
      }
    }

    return statusMap;
  }

  /// Update verification status (admin only)
  Future<void> updateVerificationStatus(
    String verificationId,
    VerificationStatus status, {
    String? rejectionReason,
    String? adminId,
  }) async {
    await _verificationsCollection.doc(verificationId).update({
      'status': status.name,
      'rejection_reason': rejectionReason,
      'reviewed_at': Timestamp.now(),
      'reviewed_by': adminId,
    });

    // Update user's verification flags
    if (status == VerificationStatus.approved) {
      final verificationDoc = await _verificationsCollection
          .doc(verificationId)
          .get();
      if (verificationDoc.exists) {
        final verification = VerificationModel.fromJson(
          verificationDoc.data()!,
        );
        await _updateUserVerificationFlag(
          verification.userId,
          verification.type,
        );
      }
    }
  }

  /// Update user's verification flag in user document
  Future<void> _updateUserVerificationFlag(
    String userId,
    VerificationType type,
  ) async {
    String fieldName;
    switch (type) {
      case VerificationType.governmentId:
        fieldName = 'isIdVerified';
        break;
      case VerificationType.drivingLicense:
        fieldName = 'isDrivingLicenseVerified';
        break;
      case VerificationType.vehicleRegistration:
        fieldName = 'isVehicleVerified';
        break;
      default:
        return;
    }

    await _firestore.collection('users').doc(userId).update({
      fieldName: true,
      'updatedAt': Timestamp.now(),
    });
  }

  /// Check if user can publish rides (requires verification)
  Future<bool> canPublishRides(String userId) async {
    final statuses = await getUserVerificationStatus(userId);
    return statuses[VerificationType.governmentId] ==
            VerificationStatus.approved &&
        statuses[VerificationType.drivingLicense] ==
            VerificationStatus.approved;
  }

  /// Check if user can make bookings (requires verification)
  Future<bool> canMakeBookings(String userId) async {
    final statuses = await getUserVerificationStatus(userId);
    return statuses[VerificationType.governmentId] ==
        VerificationStatus.approved;
  }
}
