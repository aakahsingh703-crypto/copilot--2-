import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:copilot/services/auth_service.dart';
import 'package:copilot/models/user_model.dart';

// Backend availability provider (simple boolean)
final backendAvailableProvider = Provider<bool>((ref) => true);

// Firebase auth state provider
final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

// Auth service provider
final authServiceProvider = Provider<AuthService>((ref) => AuthService());

// Current user Firestore document as a stream
final currentUserDataProvider = StreamProvider<UserModel?>((ref) {
  // Re-fetch whenever auth state changes
  ref.watch(authStateProvider);
  final auth = ref.watch(authServiceProvider);
  return auth.getCurrentUserData();
});

// User document by id as a stream
final userByIdProvider = StreamProvider.family<UserModel?, String>((ref, userId) {
  final auth = ref.watch(authServiceProvider);
  return auth.getUserById(userId);
});