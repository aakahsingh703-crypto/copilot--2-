import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:copilot/services/sos_service.dart';
import 'package:copilot/services/emergency_contact_service.dart';
import 'package:copilot/models/safety_session_model.dart';
import 'package:copilot/screens/safety/fake_cover_screen.dart';
// import 'package:local_auth/local_auth.dart'; // Uncomment after installing local_auth

final sosServiceProvider = Provider<SosService>((ref) => SosService());

class SosActivationScreen extends ConsumerStatefulWidget {
  final String rideId;
  final bool isSilentMode;

  const SosActivationScreen({
    super.key,
    required this.rideId,
    this.isSilentMode = false,
  });

  @override
  ConsumerState<SosActivationScreen> createState() =>
      _SosActivationScreenState();
}

class _SosActivationScreenState extends ConsumerState<SosActivationScreen> {
  SafetySessionModel? _session;
  bool _isLoading = true;
  bool _notificationsSent = false;
  int _notifiedContactsCount = 0;
  bool _gpsMonitoring = true;
  Timer? _locationUpdateTimer;
  Position? _currentPosition;

  @override
  void initState() {
    super.initState();
    _activateSOS();
    _startLocationUpdates();
  }

  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    super.dispose();
  }

  Future<void> _activateSOS() async {
    setState(() => _isLoading = true);

    try {
      final sosService = ref.read(sosServiceProvider);
      final session = await sosService.activateSOS(
        rideId: widget.rideId,
        isSilent: widget.isSilentMode,
        triggerReason: 'Manual activation',
      );

      setState(() {
        _session = session;
        _notificationsSent = true;
        _notifiedContactsCount = session.notificationCount;
        _isLoading = false;
      });

      // Show emergency services prompt
      if (mounted) {
        _showEmergencyServicesPrompt();
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error activating SOS: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _startLocationUpdates() {
    _locationUpdateTimer = Timer.periodic(const Duration(seconds: 5), (
      timer,
    ) async {
      try {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        setState(() => _currentPosition = position);

        if (_session != null) {
          final sosService = ref.read(sosServiceProvider);
          await sosService.updateSessionLocation(_session!.id, position);
        }
      } catch (e) {
        print('Error updating location: $e');
      }
    });
  }

  void _showEmergencyServicesPrompt() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Call Emergency Services?'),
        content: const Text(
          'Would you like to call local emergency services (Police/Ambulance)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('No, Thanks'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _callEmergencyServices();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Call Now'),
          ),
        ],
      ),
    );
  }

  Future<void> _callEmergencyServices() async {
    // Default to 112 (international emergency) or 911 (US)
    // In production, detect country and use appropriate number
    final emergencyNumber = '112'; // Can be made country-specific
    final uri = Uri(scheme: 'tel', path: emergencyNumber);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error calling emergency services: $e')),
        );
      }
    }
  }

  Future<void> _activateFakeCover() async {
    if (_session == null) return;

    try {
      final sosService = ref.read(sosServiceProvider);
      await sosService.activateFakeCover(_session!.id);

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => FakeCoverScreen(sessionId: _session!.id),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error activating fake cover: $e')),
        );
      }
    }
  }

  Future<void> _endSession() async {
    if (_session == null) return;

    // Require PIN/biometric authentication
    final authenticated = await _authenticateUser();
    if (!authenticated) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Authentication required to end SOS session'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    try {
      final sosService = ref.read(sosServiceProvider);
      await sosService.endSession(_session!.id);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('SOS session ended'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error ending session: $e')));
      }
    }
  }

  Future<bool> _authenticateUser() async {
    try {
      final localAuth = LocalAuth();
      final canCheckBiometrics = await localAuth.canCheckBiometrics();
      final isDeviceSupported = await localAuth.isDeviceSupported();
      final isAvailable = canCheckBiometrics || isDeviceSupported;

      if (isAvailable) {
        final authenticated = await localAuth.authenticate(
          localizedReason: 'Authenticate to end SOS session',
          options: const AuthenticationOptions(
            biometricOnly: false,
            stickyAuth: true,
          ),
        );
        return authenticated;
      } else {
        // Fallback to PIN entry dialog
        return await _showPinDialog();
      }
    } catch (e) {
      return await _showPinDialog();
    }
  }

  Future<bool> _showPinDialog() async {
    final pinController = TextEditingController();
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Enter PIN'),
            content: TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: 'PIN',
                hintText: 'Enter 4-digit PIN',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  // In production, verify PIN against stored value
                  Navigator.of(context).pop(true);
                },
                child: const Text('Verify'),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.red.shade50,
      appBar: AppBar(
        title: const Text('SOS Active'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Show confirmation dialog before going back
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Leave SOS Screen?'),
                content: const Text(
                  'SOS is still active. Are you sure you want to leave this screen?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop(); // Close dialog
                      Navigator.of(context).pop(); // Go back
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Leave'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Status Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.sos, color: Colors.white, size: 48),
                        const SizedBox(height: 12),
                        const Text(
                          'SOS ACTIVATED',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.isSilentMode
                              ? 'Silent mode active'
                              : 'Emergency alerts sent',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Actions Taken
                  _buildStatusCard(
                    theme,
                    icon: Icons.notifications_active,
                    title: 'Notifications Sent',
                    status: _notificationsSent ? 'Success' : 'Pending',
                    count: _notifiedContactsCount,
                    color: _notificationsSent ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(height: 16),

                  _buildStatusCard(
                    theme,
                    icon: Icons.location_on,
                    title: 'GPS Monitoring',
                    status: _gpsMonitoring ? 'Active' : 'Inactive',
                    details: _currentPosition != null
                        ? 'Lat: ${_currentPosition!.latitude.toStringAsFixed(4)}, Lng: ${_currentPosition!.longitude.toStringAsFixed(4)}'
                        : 'Updating...',
                    color: _gpsMonitoring ? Colors.green : Colors.red,
                  ),
                  const SizedBox(height: 16),

                  _buildStatusCard(
                    theme,
                    icon: Icons.people,
                    title: 'Trusted Contacts',
                    status: 'Notified',
                    details: 'Your emergency contacts have been alerted',
                    color: Colors.blue,
                  ),
                  const SizedBox(height: 32),

                  // Action Buttons
                  if (widget.isSilentMode)
                    ElevatedButton.icon(
                      onPressed: _activateFakeCover,
                      icon: const Icon(Icons.hide_source),
                      label: const Text('Activate Fake Cover Screen'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  const SizedBox(height: 16),

                  ElevatedButton.icon(
                    onPressed: _callEmergencyServices,
                    icon: const Icon(Icons.phone),
                    label: const Text('Call Emergency Services'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                  const SizedBox(height: 16),

                  OutlinedButton.icon(
                    onPressed: _endSession,
                    icon: const Icon(Icons.lock),
                    label: const Text('End SOS Session (Requires Auth)'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildStatusCard(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String status,
    int? count,
    String? details,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 32),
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
                  status,
                  style: TextStyle(color: color, fontWeight: FontWeight.w600),
                ),
                if (count != null) ...[
                  const SizedBox(height: 4),
                  Text('$count contacts notified'),
                ],
                if (details != null) ...[
                  const SizedBox(height: 4),
                  Text(details, style: theme.textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// LocalAuth wrapper - replace with actual local_auth package after installation
class LocalAuth {
  Future<bool> canCheckBiometrics() async {
    // TODO: Use actual local_auth package
    // final localAuth = LocalAuthentication();
    // return await localAuth.canCheckBiometrics;
    return false;
  }

  Future<bool> isDeviceSupported() async {
    // TODO: Use actual local_auth package
    // final localAuth = LocalAuthentication();
    // return await localAuth.isDeviceSupported();
    return false;
  }

  Future<bool> authenticate({
    required String localizedReason,
    required AuthenticationOptions options,
  }) async {
    // TODO: Use actual local_auth package
    // final localAuth = LocalAuthentication();
    // return await localAuth.authenticate(
    //   localizedReason: localizedReason,
    //   options: AuthenticationOptions(
    //     biometricOnly: options.biometricOnly,
    //     stickyAuth: options.stickyAuth,
    //   ),
    // );
    return false;
  }
}

class AuthenticationOptions {
  final bool biometricOnly;
  final bool stickyAuth;

  const AuthenticationOptions({
    required this.biometricOnly,
    required this.stickyAuth,
  });
}
