import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/models/activity_log_model.dart';
import 'package:copilot/services/activity_log_service.dart';
import 'package:intl/intl.dart';

class ActivityLogWidget extends ConsumerWidget {
  final String rideId;

  const ActivityLogWidget({
    super.key,
    required this.rideId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activityLogService = ActivityLogService();
    final activityLogsStream = activityLogService.getActivityLogs(rideId);

    return StreamBuilder<List<ActivityLogModel>>(
      stream: activityLogsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Error loading activity log: ${snapshot.error}'),
          );
        }

        final logs = snapshot.data ?? [];

        if (logs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 12),
                  Text(
                    'No activity yet',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: logs.length,
          itemBuilder: (context, index) {
            final log = logs[index];
            return _ActivityLogItem(log: log);
          },
        );
      },
    );
  }
}

class _ActivityLogItem extends StatelessWidget {
  final ActivityLogModel log;

  const _ActivityLogItem({required this.log});

  IconData _getIcon() {
    switch (log.type) {
      case ActivityLogType.bookingRequested:
        return Icons.person_add;
      case ActivityLogType.bookingApproved:
        return Icons.check_circle;
      case ActivityLogType.bookingRejected:
        return Icons.cancel;
      case ActivityLogType.bookingCancelledByPassenger:
        return Icons.person_remove;
      case ActivityLogType.bookingCancelledByDriver:
        return Icons.drive_eta;
      case ActivityLogType.bookingCancelledBySystem:
        return Icons.access_time;
      default:
        return Icons.info;
    }
  }

  Color _getIconColor() {
    switch (log.type) {
      case ActivityLogType.bookingRequested:
        return Colors.blue;
      case ActivityLogType.bookingApproved:
        return Colors.green;
      case ActivityLogType.bookingRejected:
        return Colors.red;
      case ActivityLogType.bookingCancelledByPassenger:
        return Colors.orange;
      case ActivityLogType.bookingCancelledByDriver:
        return Colors.red;
      case ActivityLogType.bookingCancelledBySystem:
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 7) {
      return DateFormat('MMM dd, yyyy').format(timestamp);
    } else if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _getIconColor().withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _getIcon(),
              color: _getIconColor(),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (log.metadata != null && log.metadata!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  if (log.metadata!['seatsBooked'] != null)
                    Text(
                      '${log.metadata!['seatsBooked']} seat(s)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  if (log.metadata!['reason'] != null)
                    Text(
                      'Reason: ${log.metadata!['reason']}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  if (log.metadata!['message'] != null)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        log.metadata!['message'],
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                ],
                const SizedBox(height: 4),
                Text(
                  _formatTimestamp(log.timestamp),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey[500],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

