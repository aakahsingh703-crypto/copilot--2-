import 'package:flutter_riverpod/flutter_riverpod.dart';

// Indicates whether a backend is available/configured (Firebase or Supabase).
// Overridden in main() after attempting Firebase initialization.
final backendAvailableStateProvider = Provider<bool>((ref) => true);