import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/providers/safety_provider.dart';
import 'package:copilot/screens/safety/emergency_contacts_screen.dart';
import 'package:copilot/screens/safety/safety_link_setup_screen.dart';
import 'package:copilot/widgets/safety_link_sharing_dialog.dart';

class SafetyCenterScreen extends ConsumerStatefulWidget {
  const SafetyCenterScreen({super.key});

  @override
  ConsumerState<SafetyCenterScreen> createState() => _SafetyCenterScreenState();
}

class _SafetyCenterScreenState extends ConsumerState<SafetyCenterScreen> {
  bool _isLoading = true;
  bool _hasCompletedSetup = false;
  int _contactCount = 0;
  String? _safetyLinkUrl;

  @override
  void initState() {
    super.initState();
    _checkSetupStatus();
  }

  Future<void> _checkSetupStatus() async {
    setState(() => _isLoading = true);
    try {
      final contactService = ref.read(emergencyContactServiceProvider);
      final safetyService = ref.read(safetyLinkServiceProvider);

      final hasSetup = await contactService.hasCompletedSafetySetup();
      final contacts = await contactService.getEmergencyContacts();
      final safetyLink = await safetyService.getSafetyLink();

      setState(() {
        _hasCompletedSetup = hasSetup;
        _contactCount = contacts.length;
        _safetyLinkUrl = safetyLink?.shareableUrl;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading safety setup: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Safety Center'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _hasCompletedSetup
          ? _buildMainContent(theme)
          : _buildSetupPrompt(theme),
    );
  }

  Widget _buildSetupPrompt(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.shield_outlined,
            size: 80,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            'Complete Your Safety Setup',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            'Add trusted emergency contacts to keep your loved ones informed during your rides.',
            style: theme.textTheme.bodyLarge?.copyWith(color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          _buildSetupStep(
            theme,
            icon: Icons.person_add,
            title: 'Add Emergency Contacts',
            description:
                'Add trusted people who will receive alerts in case of emergencies',
            stepNumber: 1,
          ),
          const SizedBox(height: 16),
          _buildSetupStep(
            theme,
            icon: Icons.verified_user,
            title: 'Verify Phone Numbers',
            description:
                'Verify your emergency contacts\' phone numbers for reliable alerts',
            stepNumber: 2,
          ),
          const SizedBox(height: 16),
          _buildSetupStep(
            theme,
            icon: Icons.link,
            title: 'Set Up Safety Link',
            description:
                'Create a permanent link to share your trip status with trusted people',
            stepNumber: 3,
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context)
                  .push(
                    MaterialPageRoute(
                      builder: (_) => const EmergencyContactsScreen(),
                    ),
                  )
                  .then((_) => _checkSetupStatus());
            },
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Get Started'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSetupStep(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String description,
    required int stepNumber,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$stepNumber',
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Safety Status Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.primary.withOpacity(0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Icon(Icons.check_circle, size: 48, color: Colors.white),
                const SizedBox(height: 12),
                Text(
                  'Safety Setup Complete',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your safety features are active',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Emergency Contacts Section
          _buildSectionCard(
            theme,
            icon: Icons.emergency,
            title: 'Emergency Contacts',
            subtitle:
                '$_contactCount contact${_contactCount != 1 ? 's' : ''} added',
            onTap: () {
              Navigator.of(context)
                  .push(
                    MaterialPageRoute(
                      builder: (_) => const EmergencyContactsScreen(),
                    ),
                  )
                  .then((_) => _checkSetupStatus());
            },
            trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
          ),
          const SizedBox(height: 16),

          // Safety Link Section
          _buildSectionCard(
            theme,
            icon: Icons.link,
            title: 'Safety Link',
            subtitle: _safetyLinkUrl != null
                ? 'Share your trip status with trusted people'
                : 'Set up your permanent safety link',
            onTap: _safetyLinkUrl != null
                ? () => _showShareSafetyLinkDialog()
                : () {
                    Navigator.of(context)
                        .push(
                          MaterialPageRoute(
                            builder: (_) => const SafetyLinkSetupScreen(),
                          ),
                        )
                        .then((_) => _checkSetupStatus());
                  },
            trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
          ),
          const SizedBox(height: 24),

          // Quick Actions
          Text(
            'Quick Actions',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildActionButton(
            theme,
            icon: Icons.sos,
            title: 'SOS Emergency',
            subtitle: 'Send emergency alert to all contacts',
            color: Colors.red,
            onTap: () => _showSOSDialog(),
          ),
          const SizedBox(height: 12),
          _buildActionButton(
            theme,
            icon: Icons.info_outline,
            title: 'Safety Tips',
            subtitle: 'Learn about staying safe during rides',
            color: theme.colorScheme.primary,
            onTap: () => _showSafetyTips(),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return Card(
      elevation: 2,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: theme.colorScheme.primary),
        ),
        title: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }

  Widget _buildActionButton(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
        onTap: onTap,
      ),
    );
  }

  void _showShareSafetyLinkDialog() {
    showDialog(
      context: context,
      builder: (context) =>
          SafetyLinkSharingDialog(safetyLinkUrl: _safetyLinkUrl ?? ''),
    );
  }

  void _showSOSDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('SOS Emergency Alert'),
        content: const Text(
          'This will send an emergency alert to all your verified emergency contacts. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _sendSOSAlert();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Send Alert'),
          ),
        ],
      ),
    );
  }

  Future<void> _sendSOSAlert() async {
    try {
      final contactService = ref.read(emergencyContactServiceProvider);
      await contactService.sendEmergencyAlert(
        rideId: '', // Will be set when on an active ride
        message: 'Emergency SOS alert from user',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Emergency alert sent to all contacts'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending alert: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showSafetyTips() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Safety Tips'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTip('Share your trip details with trusted contacts'),
              _buildTip('Verify driver/passenger identity before the ride'),
              _buildTip('Share your live location during the trip'),
              _buildTip(
                'Trust your instincts - if something feels wrong, cancel',
              ),
              _buildTip('Keep your phone charged and accessible'),
              _buildTip('Use the SOS button in case of emergency'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildTip(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle, size: 20, color: Colors.green),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
