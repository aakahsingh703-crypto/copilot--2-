import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/services/profile_service.dart';
import 'package:copilot/models/vehicle_model.dart';
import 'package:copilot/providers/auth_provider.dart';

final profileServiceProvider = Provider<ProfileService>(
  (ref) => ProfileService(),
);

final userVehiclesProvider = StreamProvider<List<VehicleModel>>((ref) {
  final authService = ref.watch(authServiceProvider);
  final profileService = ref.watch(profileServiceProvider);
  final user = authService.currentUser;

  if (user == null) {
    return Stream.value([]);
  }

  // Create a stream that polls for updates
  return Stream.periodic(
    const Duration(seconds: 5),
    (_) => profileService.getUserVehicles(user.uid),
  ).asyncMap((future) => future);
});

final userVehiclesFutureProvider = FutureProvider<List<VehicleModel>>((
  ref,
) async {
  final authService = ref.watch(authServiceProvider);
  final profileService = ref.watch(profileServiceProvider);
  final user = authService.currentUser;

  if (user == null) {
    return [];
  }

  return await profileService.getUserVehicles(user.uid);
});
