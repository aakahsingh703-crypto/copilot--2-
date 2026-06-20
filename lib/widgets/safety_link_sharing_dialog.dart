import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/models/safety_link_model.dart';
// import 'package:share_plus/share_plus.dart'; // Uncomment after running: flutter pub get

class SafetyLinkSharingDialog extends ConsumerStatefulWidget {
  final SafetyLinkModel? safetyLink;
  final String? safetyLinkUrl;

  const SafetyLinkSharingDialog({
    super.key,
    this.safetyLink,
    this.safetyLinkUrl,
  }) : assert(
         safetyLink != null || safetyLinkUrl != null,
         'Either safetyLink or safetyLinkUrl must be provided',
       );

  @override
  ConsumerState<SafetyLinkSharingDialog> createState() =>
      _SafetyLinkSharingDialogState();
}

class _SafetyLinkSharingDialogState
    extends ConsumerState<SafetyLinkSharingDialog> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final link = widget.safetyLink;
    final linkUrl = widget.safetyLinkUrl ?? link?.shareableUrl ?? '';

    return AlertDialog(
      title: const Text('Safety Link Details'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoRow(
              icon: Icons.link,
              label: 'Link',
              value: linkUrl,
              onCopy: () => _copyToClipboard(context, linkUrl),
            ),
            if (link != null) ...[
              const SizedBox(height: 16),
              _buildInfoRow(
                icon: Icons.info_outline,
                label: 'Status',
                value: link.isActive ? 'Active' : 'Inactive',
                valueColor: link.isActive ? Colors.green : Colors.grey,
              ),
              if (link.rideId.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildInfoRow(
                  icon: Icons.directions_car,
                  label: 'Active Ride',
                  value: 'Yes',
                ),
              ],
              const SizedBox(height: 16),
              _buildInfoRow(
                icon: Icons.visibility,
                label: 'Access Count',
                value: '${link.accessCount} times',
              ),
              if (link.lastAccessedAt != null) ...[
                const SizedBox(height: 16),
                _buildInfoRow(
                  icon: Icons.access_time,
                  label: 'Last Accessed',
                  value: _formatDate(link.lastAccessedAt!),
                ),
              ],
            ],
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),
            const Text(
              'What can trusted people see?',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            _buildFeatureItem('Live trip status'),
            _buildFeatureItem('Trip details (route, time, date)'),
            _buildFeatureItem('Your profile information'),
            _buildFeatureItem('Real-time location (if enabled)'),
            _buildFeatureItem('Expected arrival time'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        ElevatedButton.icon(
          onPressed: () => _shareLink(context, linkUrl),
          icon: const Icon(Icons.share),
          label: const Text('Share Link'),
        ),
      ],
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
    VoidCallback? onCopy,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: valueColor,
                      ),
                    ),
                  ),
                  if (onCopy != null)
                    IconButton(
                      icon: const Icon(Icons.copy, size: 18),
                      onPressed: onCopy,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(Icons.check_circle, size: 16, color: Colors.green[600]),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Link copied to clipboard')));
  }

  Future<void> _shareLink(BuildContext context, String linkUrl) async {
    try {
      // Copy to clipboard as fallback (works without share_plus package)
      await Clipboard.setData(ClipboardData(text: linkUrl));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Link copied to clipboard! You can now paste it to share.',
            ),
            duration: Duration(seconds: 3),
          ),
        );
      }

      // TODO: Uncomment after installing share_plus package (run: flutter pub get)
      // await Share.share(
      //   'Track my trip in real-time: $linkUrl\n\nThis link allows you to see my live location, trip details, and expected arrival time.',
      //   subject: 'My Safety Link - Copilot',
      // );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error sharing: $e')));
      }
    }
  }
}
