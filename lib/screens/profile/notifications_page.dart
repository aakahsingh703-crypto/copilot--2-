import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:copilot/models/app_notification.dart';
import 'package:copilot/providers/auth_provider.dart';
import 'package:copilot/providers/notification_provider.dart';
import 'package:copilot/services/notification_service.dart';

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({Key? key}) : super(key: key);

  @override
  ConsumerState<NotificationsPage> createState() =>
      _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  bool rideNotifications = true;
  bool promoNotifications = true;
  bool appUpdates = false;
  bool soundEnabled = true;

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(userNotificationsProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        backgroundColor: const Color(0xFF3A86FF),
        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _markAllAsRead,
                  child: const Text(
                    'Mark all as read',
                    style: TextStyle(
                      color: Color(0xFF3A86FF),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _confirmClear,
                  child: const Text(
                    'Clear all',
                    style: TextStyle(
                      color: Color(0xFF3A86FF),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: notificationsAsync.when(
              data: (notifications) {
                if (notifications.isEmpty) {
                  return const EmptyNotifications();
                }
                return ListView.builder(
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    final notification = notifications[index];
                    final subtitle =
                        (notification.extra?['detail'] as String?) ??
                            notification.body;
                    return NotificationItemWidget(
                      notification: notification,
                      onTap: () => _markAsRead(notification.id),
                      subtitle: subtitle,
                      timestampLabel: _formatTimestamp(notification.createdAt),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const Center(
                child: Text('Unable to load notifications'),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Notification Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          NotificationSettings(
            rideNotifications: rideNotifications,
            promoNotifications: promoNotifications,
            appUpdates: appUpdates,
            soundEnabled: soundEnabled,
            onRideNotificationsChanged: (value) {
              setState(() => rideNotifications = value);
            },
            onPromoNotificationsChanged: (value) {
              setState(() => promoNotifications = value);
            },
            onAppUpdatesChanged: (value) {
              setState(() => appUpdates = value);
            },
            onSoundEnabledChanged: (value) {
              setState(() => soundEnabled = value);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _markAllAsRead() async {
    final user = _currentUser;
    if (user == null) return;
    await ref.read(notificationServiceProvider).markAllAsRead(user.uid);
  }

  Future<void> _markAsRead(String notificationId) async {
    final user = _currentUser;
    if (user == null) return;
    await ref
        .read(notificationServiceProvider)
        .markAsRead(user.uid, notificationId);
  }

  Future<void> _confirmClear() async {
    final user = _currentUser;
    if (user == null) return;
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Clear all notifications?'),
          content: const Text('This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Clear'),
            ),
          ],
        );
      },
    );
    if (shouldClear == true) {
      await ref.read(notificationServiceProvider).clearNotifications(user.uid);
    }
  }

  String _formatTimestamp(DateTime createdAt) {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${diff.inDays} days ago';
  }

  User? get _currentUser {
    final authState = ref.read(authStateProvider);
    return authState.whenOrNull(data: (user) => user);
  }
}

class NotificationItemWidget extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;
  final String subtitle;
  final String timestampLabel;

  const NotificationItemWidget({
    super.key,
    required this.notification,
    required this.onTap,
    required this.subtitle,
    required this.timestampLabel,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: notification.read ? Colors.white : const Color(0xFFF0F7FF),
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _iconColor(notification.type),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _iconData(notification.type),
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.grey[600], fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    timestampLabel,
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                ],
              ),
            ),
            if (!notification.read)
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF3A86FF),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _iconColor(String type) {
    switch (type) {
      case 'ride':
        return const Color(0xFF3A86FF);
      case 'promo':
        return const Color(0xFFFF006E);
      case 'system':
        return const Color(0xFF8338EC);
      default:
        return const Color(0xFF3A86FF);
    }
  }

  IconData _iconData(String type) {
    switch (type) {
      case 'ride':
        return Icons.directions_car;
      case 'promo':
        return Icons.local_offer;
      case 'system':
        return Icons.settings;
      default:
        return Icons.notifications;
    }
  }
}

// Empty State Widget
class EmptyNotifications extends StatelessWidget {
  const EmptyNotifications({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No notifications yet',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Text(
              'When you have notifications, they\'ll appear here',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[500]),
            ),
          ),
        ],
      ),
    );
  }
}

// Settings Widget
class NotificationSettings extends StatelessWidget {
  final bool rideNotifications;
  final bool promoNotifications;
  final bool appUpdates;
  final bool soundEnabled;
  final ValueChanged<bool> onRideNotificationsChanged;
  final ValueChanged<bool> onPromoNotificationsChanged;
  final ValueChanged<bool> onAppUpdatesChanged;
  final ValueChanged<bool> onSoundEnabledChanged;

  const NotificationSettings({
    Key? key,
    required this.rideNotifications,
    required this.promoNotifications,
    required this.appUpdates,
    required this.soundEnabled,
    required this.onRideNotificationsChanged,
    required this.onPromoNotificationsChanged,
    required this.onAppUpdatesChanged,
    required this.onSoundEnabledChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          _buildSettingRow(
            'Ride notifications',
            rideNotifications,
            onRideNotificationsChanged,
          ),
          const SizedBox(height: 16),
          _buildSettingRow(
            'Promotions & offers',
            promoNotifications,
            onPromoNotificationsChanged,
          ),
          const SizedBox(height: 16),
          _buildSettingRow('App updates', appUpdates, onAppUpdatesChanged),
          const SizedBox(height: 16),
          _buildSettingRow('Sound', soundEnabled, onSoundEnabledChanged),
        ],
      ),
    );
  }

  Widget _buildSettingRow(
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 16)),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: const Color(0xFF3A86FF),
        ),
      ],
    );
  }
}
