import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/services/notification_service.dart';
import 'package:copilot/models/app_notification.dart';
import 'package:copilot/providers/auth_provider.dart';

final userNotificationsProvider =
    StreamProvider.autoDispose<List<AppNotification>>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (user) {
      if (user == null) {
        return Stream.value(<AppNotification>[]);
      }
      final service = ref.watch(notificationServiceProvider);
      return service.streamNotifications(user.uid);
    },
    loading: () => const Stream.empty(),
    error: (_, __) => Stream.value(<AppNotification>[]),
  );
});

