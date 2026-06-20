import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/models/emergency_contact_model.dart';
import 'package:copilot/services/auth_service.dart';
import 'package:copilot/services/notification_service.dart';

class EmergencyContactService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService;
  final NotificationService _notificationService;

  EmergencyContactService({
    AuthService? authService,
    NotificationService? notificationService,
  }) : _authService = authService ?? AuthService(),
       _notificationService = notificationService ?? NotificationService();

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('emergency_contacts');

  /// Get all emergency contacts for current user
  Future<List<EmergencyContactModel>> getEmergencyContacts() async {
    final user = _authService.currentUser;
    if (user == null) return [];

    try {
      // Use single orderBy to avoid composite index requirement, sort client-side
      final snapshot = await _collection
          .where('user_id', isEqualTo: user.uid)
          .orderBy('is_primary', descending: true)
          .get();

      final contacts = snapshot.docs
          .map((doc) => EmergencyContactModel.fromJson(doc.data()))
          .toList();

      // Sort by is_primary first (already done by query), then by created_at
      contacts.sort((a, b) {
        if (a.isPrimary != b.isPrimary) {
          return a.isPrimary ? -1 : 1;
        }
        return a.createdAt.compareTo(b.createdAt);
      });

      return contacts;
    } catch (e) {
      print('Error fetching emergency contacts: $e');
      return [];
    }
  }

  /// Stream of emergency contacts for real-time updates
  Stream<List<EmergencyContactModel>> getEmergencyContactsStream() {
    final user = _authService.currentUser;
    if (user == null) return Stream.value([]);

    // Use single orderBy to avoid composite index requirement, sort client-side
    return _collection
        .where('user_id', isEqualTo: user.uid)
        .orderBy('is_primary', descending: true)
        .snapshots()
        .map((snapshot) {
          final contacts = snapshot.docs
              .map((doc) => EmergencyContactModel.fromJson(doc.data()))
              .toList();
          // Sort by is_primary first (already done by query), then by created_at
          contacts.sort((a, b) {
            if (a.isPrimary != b.isPrimary) {
              return a.isPrimary ? -1 : 1;
            }
            return a.createdAt.compareTo(b.createdAt);
          });
          return contacts;
        });
  }

  /// Add a new emergency contact
  Future<String> addEmergencyContact({
    required String name,
    required String phoneNumber,
    String? email,
    String? relationship,
    bool isPrimary = false,
  }) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    // Validate phone number format (basic validation)
    if (!_isValidPhoneNumber(phoneNumber)) {
      throw Exception('Invalid phone number format');
    }

    // Check if phone number already exists for this user
    final existing = await _collection
        .where('user_id', isEqualTo: user.uid)
        .where('phone_number', isEqualTo: phoneNumber)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      throw Exception(
        'This phone number is already added as an emergency contact',
      );
    }

    // If this is set as primary, unset other primary contacts
    if (isPrimary) {
      await _unsetPrimaryContacts(user.uid);
    }

    final contact = EmergencyContactModel(
      id: '',
      userId: user.uid,
      name: name,
      phoneNumber: phoneNumber,
      email: email,
      relationship: relationship,
      isVerified: false, // Will be verified via OTP
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      isPrimary: isPrimary,
    );

    final docRef = await _collection.add(contact.toJson());
    await docRef.update({'id': docRef.id});

    // Send verification code (in production, use SMS service)
    await _sendVerificationCode(phoneNumber, docRef.id);

    return docRef.id;
  }

  /// Update an emergency contact
  Future<void> updateEmergencyContact({
    required String contactId,
    String? name,
    String? phoneNumber,
    String? email,
    String? relationship,
    bool? isPrimary,
  }) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final docRef = _collection.doc(contactId);
    final doc = await docRef.get();
    if (!doc.exists) throw Exception('Contact not found');

    final contact = EmergencyContactModel.fromJson(doc.data()!);
    if (contact.userId != user.uid) {
      throw Exception('Unauthorized');
    }

    final updates = <String, dynamic>{'updated_at': Timestamp.now()};

    if (name != null) updates['name'] = name;
    if (phoneNumber != null) {
      if (!_isValidPhoneNumber(phoneNumber)) {
        throw Exception('Invalid phone number format');
      }
      updates['phone_number'] = phoneNumber;
      updates['is_verified'] =
          false; // Require re-verification if phone changes
    }
    if (email != null) updates['email'] = email;
    if (relationship != null) updates['relationship'] = relationship;
    if (isPrimary != null) {
      updates['is_primary'] = isPrimary;
      if (isPrimary) {
        await _unsetPrimaryContacts(user.uid, excludeId: contactId);
      }
    }

    await docRef.update(updates);
  }

  /// Delete an emergency contact
  Future<void> deleteEmergencyContact(String contactId) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final docRef = _collection.doc(contactId);
    final doc = await docRef.get();
    if (!doc.exists) throw Exception('Contact not found');

    final contact = EmergencyContactModel.fromJson(doc.data()!);
    if (contact.userId != user.uid) {
      throw Exception('Unauthorized');
    }

    await docRef.delete();
  }

  /// Verify phone number with OTP code
  Future<void> verifyPhoneNumber(String contactId, String otpCode) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final docRef = _collection.doc(contactId);
    final doc = await docRef.get();
    if (!doc.exists) throw Exception('Contact not found');

    final contact = EmergencyContactModel.fromJson(doc.data()!);
    if (contact.userId != user.uid) {
      throw Exception('Unauthorized');
    }

    // In production, verify OTP with SMS service
    // For now, accept any 6-digit code as valid
    if (otpCode.length != 6 || !otpCode.contains(RegExp(r'^\d+$'))) {
      throw Exception('Invalid verification code');
    }

    // TODO: Implement actual OTP verification with SMS service
    // For now, we'll just mark as verified
    await docRef.update({'is_verified': true, 'updated_at': Timestamp.now()});
  }

  /// Resend verification code
  Future<void> resendVerificationCode(String contactId) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final docRef = _collection.doc(contactId);
    final doc = await docRef.get();
    if (!doc.exists) throw Exception('Contact not found');

    final contact = EmergencyContactModel.fromJson(doc.data()!);
    if (contact.userId != user.uid) {
      throw Exception('Unauthorized');
    }

    await _sendVerificationCode(contact.phoneNumber, contactId);
  }

  /// Send emergency alert to all verified contacts
  Future<void> sendEmergencyAlert({
    required String rideId,
    required String message,
    Map<String, dynamic>? locationData,
    String? safetyLinkUrl,
  }) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final contacts = await getEmergencyContacts();
    final verifiedContacts = contacts.where((c) => c.isVerified).toList();

    if (verifiedContacts.isEmpty) {
      throw Exception('No verified emergency contacts found');
    }

    // Send notifications to all verified contacts
    // In production, this would also send SMS/email alerts
    for (final contact in verifiedContacts) {
      try {
        // Send in-app notification if contact is a user
        // For now, we'll just log it - in production, integrate with SMS/email service
        print(
          'Emergency alert sent to ${contact.name} at ${contact.phoneNumber}',
        );

        // TODO: Integrate with SMS/email service to send actual alerts
        // await _sendSMSAlert(contact.phoneNumber, message);
        // await _sendEmailAlert(contact.email, message);
      } catch (e) {
        print('Error sending alert to ${contact.name}: $e');
      }
    }
  }

  /// Check if user has completed safety setup
  Future<bool> hasCompletedSafetySetup() async {
    final contacts = await getEmergencyContacts();
    final verifiedContacts = contacts.where((c) => c.isVerified).toList();
    return verifiedContacts.isNotEmpty;
  }

  /// Get primary emergency contact
  Future<EmergencyContactModel?> getPrimaryContact() async {
    final contacts = await getEmergencyContacts();
    return contacts.firstWhere(
      (c) => c.isPrimary,
      orElse: () =>
          contacts.isNotEmpty ? contacts.first : throw Exception('No contacts'),
    );
  }

  // Private helper methods

  bool _isValidPhoneNumber(String phone) {
    // Basic phone number validation (E.164 format)
    final phoneRegex = RegExp(r'^\+?[1-9]\d{1,14}$');
    // Also accept formats like (123) 456-7890, 123-456-7890, etc.
    final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
    return phoneRegex.hasMatch(cleaned) || cleaned.length >= 10;
  }

  Future<void> _unsetPrimaryContacts(String userId, {String? excludeId}) async {
    final snapshot = await _collection
        .where('user_id', isEqualTo: userId)
        .where('is_primary', isEqualTo: true)
        .get();

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      if (excludeId == null || doc.id != excludeId) {
        batch.update(doc.reference, {
          'is_primary': false,
          'updated_at': Timestamp.now(),
        });
      }
    }
    await batch.commit();
  }

  Future<void> _sendVerificationCode(
    String phoneNumber,
    String contactId,
  ) async {
    // Generate 6-digit OTP
    final otpCode = (100000 + (DateTime.now().millisecondsSinceEpoch % 900000))
        .toString();

    // Store OTP temporarily (in production, use a proper OTP service)
    await _firestore
        .collection('emergency_contact_verifications')
        .doc(contactId)
        .set({
          'otp_code': otpCode,
          'phone_number': phoneNumber,
          'created_at': Timestamp.now(),
          'expires_at': Timestamp.fromDate(
            DateTime.now().add(const Duration(minutes: 10)),
          ),
        });

    // In production, send SMS via Twilio, AWS SNS, etc.
    print('Verification code for $phoneNumber: $otpCode');
    // TODO: await _smsService.send(phoneNumber, 'Your verification code is: $otpCode');
  }
}
