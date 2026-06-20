import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/providers/safety_provider.dart';
import 'package:copilot/widgets/safety_link_sharing_dialog.dart';

class SafetyLinkSetupScreen extends ConsumerStatefulWidget {
  const SafetyLinkSetupScreen({super.key});

  @override
  ConsumerState<SafetyLinkSetupScreen> createState() =>
      _SafetyLinkSetupScreenState();
}

class _SafetyLinkSetupScreenState extends ConsumerState<SafetyLinkSetupScreen> {
  bool _isLoading = false;
  String? _safetyLinkUrl;

  @override
  void initState() {
    super.initState();
    _createSafetyLink();
  }

  Future<void> _createSafetyLink() async {
    setState(() => _isLoading = true);

    try {
      final service = ref.read(safetyLinkServiceProvider);
      final link = await service.getOrCreateSafetyLink();
      setState(() {
        _safetyLinkUrl = link.shareableUrl;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating safety link: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Safety Link Setup'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.link, size: 80, color: theme.colorScheme.primary),
                  const SizedBox(height: 24),
                  Text(
                    'Your Safety Link is Ready',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Share this permanent link with trusted people so they can track your trips in real-time.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'What people can see:',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildFeatureItem(
                          theme,
                          Icons.location_on,
                          'Live trip status and location',
                        ),
                        _buildFeatureItem(
                          theme,
                          Icons.route,
                          'Trip details (route, time, date)',
                        ),
                        _buildFeatureItem(
                          theme,
                          Icons.person,
                          'Your profile information',
                        ),
                        _buildFeatureItem(
                          theme,
                          Icons.access_time,
                          'Expected arrival time',
                        ),
                        _buildFeatureItem(
                          theme,
                          Icons.map,
                          'Route map with real-time updates',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  if (_safetyLinkUrl != null) ...[
                    ElevatedButton.icon(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => SafetyLinkSharingDialog(
                            safetyLinkUrl: _safetyLinkUrl!,
                          ),
                        );
                      },
                      icon: const Icon(Icons.share),
                      label: const Text('Share Safety Link'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.check),
                      label: const Text('Done'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ] else
                    ElevatedButton(
                      onPressed: _createSafetyLink,
                      child: const Text('Create Safety Link'),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildFeatureItem(ThemeData theme, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
