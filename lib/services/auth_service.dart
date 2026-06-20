// services/auth_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:copilot/models/user_model.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'dart:convert';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  User? get currentUser => _auth.currentUser;

  // Auth state changes stream - automatically persists user session
  // Firebase Auth persists authentication state by default, so users stay logged in
  // across app restarts until they explicitly sign out
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Validate phone number format (E.164 format)
  bool _isValidPhoneNumber(String phoneNumber) {
    // E.164 format: +[country code][number] (e.g., +911234567890)
    final phoneRegex = RegExp(r'^\+[1-9]\d{1,14}$');
    return phoneRegex.hasMatch(phoneNumber);
  }

  // Normalize phone number to E.164 format
  String _normalizePhoneNumber(String phoneNumber) {
    // Remove all spaces, dashes, and parentheses
    String cleaned = phoneNumber.replaceAll(RegExp(r'[\s\-\(\)]'), '');

    // If it doesn't start with +, add it
    if (!cleaned.startsWith('+')) {
      cleaned = '+$cleaned';
    }

    return cleaned;
  }

  // Send OTP to phone number
  Future<String> verifyPhoneNumber({
    required String phoneNumber,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(FirebaseAuthException) onVerificationFailed,
    required void Function(PhoneAuthCredential) onVerificationCompleted,
    required void Function(String) onCodeAutoRetrievalTimeout,
  }) async {
    try {
      // Normalize and validate phone number
      final normalizedPhone = _normalizePhoneNumber(phoneNumber);

      if (!_isValidPhoneNumber(normalizedPhone)) {
        throw FirebaseAuthException(
          code: 'invalid-phone-number',
          message:
              'Invalid phone number format. Please use E.164 format (e.g., +911234567890)',
        );
      }

      // ignore: avoid_print
      print('[OTP] Starting verifyPhoneNumber for $normalizedPhone');

      // For web platform, use RecaptchaVerifier
      if (kIsWeb) {
        // Web requires reCAPTCHA
        await _auth.verifyPhoneNumber(
          phoneNumber: normalizedPhone,
          verificationCompleted: onVerificationCompleted,
          verificationFailed: onVerificationFailed,
          codeSent: (String verificationId, int? forceResendingToken) {
            // ignore: avoid_print
            print(
              '[OTP] codeSent callback invoked with verificationId: $verificationId',
            );
            if (forceResendingToken != null) {
              // ignore: avoid_print
              print('[OTP] Resend token available: $forceResendingToken');
            }
            onCodeSent(verificationId, forceResendingToken);
          },
          codeAutoRetrievalTimeout: onCodeAutoRetrievalTimeout,
          timeout: const Duration(seconds: 60),
        );
      } else {
        // Mobile platforms (Android/iOS)
        await _auth.verifyPhoneNumber(
          phoneNumber: normalizedPhone,
          verificationCompleted: onVerificationCompleted,
          verificationFailed: onVerificationFailed,
          codeSent: (String verificationId, int? forceResendingToken) {
            // ignore: avoid_print
            print(
              '[OTP] codeSent callback invoked with verificationId: $verificationId',
            );
            if (forceResendingToken != null) {
              // ignore: avoid_print
              print('[OTP] Resend token available: $forceResendingToken');
            }
            onCodeSent(verificationId, forceResendingToken);
          },
          codeAutoRetrievalTimeout: onCodeAutoRetrievalTimeout,
          timeout: const Duration(seconds: 60),
        );
      }

      // ignore: avoid_print
      print('[OTP] verifyPhoneNumber completed without exception');
      return 'OTP sent successfully';
    } catch (e) {
      // ignore: avoid_print
      print('[OTP] verifyPhoneNumber error: $e');
      if (e is FirebaseAuthException) {
        rethrow;
      }
      throw FirebaseAuthException(
        code: 'unknown-error',
        message: 'Failed to send OTP: ${e.toString()}',
      );
    }
  }

  // Sign in with phone credential
  Future<UserCredential> signInWithPhoneCredential(
    PhoneAuthCredential credential,
  ) async {
    return await _auth.signInWithCredential(credential);
  }

  // Create user in Firestore after phone verification
  Future<void> createUserInFirestore(User user, UserModel userModel) async {
    await _firestore.collection('users').doc(user.uid).set(userModel.toJson());
  }

  // Update user in Firestore
  Future<void> updateUserInFirestore(UserModel userModel) async {
    await _firestore
        .collection('users')
        .doc(userModel.id)
        .update(userModel.toJson());
  }

  // Get current user data from Firestore as Stream
  Stream<UserModel?> getCurrentUserData() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);

    return _firestore.collection('users').doc(user.uid).snapshots().map((
      snapshot,
    ) {
      if (snapshot.exists) {
        return UserModel.fromJson(snapshot.data()!);
      }
      return null;
    });
  }

  // Get current user data once
  Future<UserModel?> getCurrentUserDataOnce() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final snapshot = await _firestore.collection('users').doc(user.uid).get();
    if (snapshot.exists) {
      return UserModel.fromJson(snapshot.data()!);
    }
    return null;
  }

  // Get user by ID as Stream
  Stream<UserModel?> getUserById(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((
      snapshot,
    ) {
      if (snapshot.exists) {
        return UserModel.fromJson(snapshot.data()!);
      }
      return null;
    });
  }

  // Get user by ID once
  Future<UserModel?> getUserByIdOnce(String userId) async {
    final doc = await _firestore.collection('users').doc(userId).get();
    if (doc.exists) {
      return UserModel.fromJson(doc.data()!);
    }
    return null;
  }

  // Update user email in Firestore profile
  Future<void> updateUserEmail(String newEmail) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _firestore.collection('users').doc(user.uid).update({
      'email': newEmail,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Upload profile photo
  Future<String> uploadProfilePhotoBytes(
    Uint8List bytes,
    String fileName,
  ) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    try {
      // Upload to Firebase Storage
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final ref = _storage.ref().child('profiles/${user.uid}/$timestamp.jpg');

      // Upload bytes
      await ref.putData(
        bytes,
        SettableMetadata(
          contentType: 'image/jpeg',
          cacheControl: 'public, max-age=31536000',
        ),
      );

      // Get download URL
      final downloadUrl = await ref.getDownloadURL();

      // Update user document in Firestore
      await _firestore.collection('users').doc(user.uid).update({
        'photoUrl': downloadUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Also update Firebase Auth profile photo URL
      await user.updatePhotoURL(downloadUrl);
      await user.reload();

      return downloadUrl;
    } catch (e) {
      throw Exception('Failed to upload profile photo: $e');
    }
  }

  // Helper: Generate email from phone number for Firebase Auth
  String _generateEmailFromPhone(String phone) {
    // Remove + and special characters, use as email
    final cleanPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
    return '$cleanPhone@easyride.app';
  }

  // Helper: Hash password (simple SHA256 for now - in production use bcrypt)
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Sign up with phone and password
  Future<UserCredential> signUpWithPhoneAndPassword({
    required String phone,
    required String password,
    required String name,
    String? email,
  }) async {
    // Generate email from phone if not provided
    final userEmail = email ?? _generateEmailFromPhone(phone);

    // Create Firebase Auth account with email/password
    final userCredential = await _auth.createUserWithEmailAndPassword(
      email: userEmail,
      password: password,
    );

    // Hash password for storage
    final passwordHash = _hashPassword(password);

    // Create user document in Firestore
    final now = DateTime.now();
    final userModel = UserModel(
      id: userCredential.user!.uid,
      email: userEmail,
      phone: phone,
      name: name,
      photoUrl: '',
      createdAt: now,
      updatedAt: now,
      rating: 0.0,
      totalRides: 0,
    );

    // Store user data with password hash
    final userData = userModel.toJson();
    userData['passwordHash'] = passwordHash; // Store password hash
    await _firestore
        .collection('users')
        .doc(userCredential.user!.uid)
        .set(userData);

    return userCredential;
  }

  // Check if user exists by phone number
  Future<bool> userExistsByPhone(String phone) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('phone', isEqualTo: phone)
          .limit(1)
          .get();
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      // ignore: avoid_print
      print('[AuthService] Error checking user existence by phone: $e');
      return false;
    }
  }

  // Check if user exists by email
  Future<bool> userExistsByEmail(String email) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: email.toLowerCase().trim())
          .limit(1)
          .get();
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      // ignore: avoid_print
      print('[AuthService] Error checking user existence by email: $e');
      return false;
    }
  }

  // Check if user exists by phone or email
  Future<Map<String, bool>> checkUserExists({
    required String phone,
    required String email,
  }) async {
    final phoneExists = await userExistsByPhone(phone);
    final emailExists = await userExistsByEmail(email);
    return {'phone': phoneExists, 'email': emailExists};
  }

  // Sign in with phone and password
  Future<UserCredential> signInWithPhoneAndPassword({
    required String phone,
    required String password,
  }) async {
    // Find user by phone number in Firestore
    final querySnapshot = await _firestore
        .collection('users')
        .where('phone', isEqualTo: phone)
        .limit(1)
        .get();

    if (querySnapshot.docs.isEmpty) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No account found with this phone number',
      );
    }

    final userDoc = querySnapshot.docs.first;
    final userData = userDoc.data();
    final storedPasswordHash = userData['passwordHash'] as String?;

    // Verify password
    if (storedPasswordHash == null) {
      throw FirebaseAuthException(
        code: 'invalid-credential',
        message: 'Password not set for this account. Please use OTP login.',
      );
    }

    final passwordHash = _hashPassword(password);
    if (passwordHash != storedPasswordHash) {
      throw FirebaseAuthException(
        code: 'wrong-password',
        message: 'Incorrect password',
      );
    }

    // Get user email (from Firestore or generate from phone)
    final userEmail =
        userData['email'] as String? ?? _generateEmailFromPhone(phone);

    // Sign in with Firebase Auth using email/password
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: userEmail,
        password: password,
      );

      // Ensure Firestore user document exists and is up to date
      final existingUser = await getCurrentUserDataOnce();
      if (existingUser == null) {
        // User document doesn't exist, create it
        final now = DateTime.now();
        final userModel = UserModel(
          id: userCredential.user!.uid,
          email: userEmail,
          phone: phone,
          name: userData['name'] as String? ?? '',
          photoUrl: userData['photoUrl'] as String? ?? '',
          createdAt: (userData['createdAt'] as Timestamp?)?.toDate() ?? now,
          updatedAt: now,
          rating: (userData['rating'] ?? 0.0).toDouble(),
          totalRides: userData['totalRides'] ?? 0,
        );
        final userDataToStore = userModel.toJson();
        userDataToStore['passwordHash'] = storedPasswordHash;
        await _firestore
            .collection('users')
            .doc(userCredential.user!.uid)
            .set(userDataToStore);
      }

      return userCredential;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'wrong-password') {
        // If Firebase Auth account doesn't exist, create it
        // This handles the case where user was created via OTP but wants to use password
        final userCredential = await _auth.createUserWithEmailAndPassword(
          email: userEmail,
          password: password,
        );

        // Update Firestore document with new Firebase Auth UID if different
        if (userDoc.id != userCredential.user!.uid) {
          // Migrate data to new UID
          await _firestore
              .collection('users')
              .doc(userCredential.user!.uid)
              .set(userData);
          await _firestore.collection('users').doc(userDoc.id).delete();
        }

        return userCredential;
      }
      rethrow;
    }
  }

  // Get user by phone number
  Future<UserModel?> getUserByPhone(String phone) async {
    final querySnapshot = await _firestore
        .collection('users')
        .where('phone', isEqualTo: phone)
        .limit(1)
        .get();

    if (querySnapshot.docs.isEmpty) {
      return null;
    }

    final userData = querySnapshot.docs.first.data();
    return UserModel.fromJson(userData);
  }
}
