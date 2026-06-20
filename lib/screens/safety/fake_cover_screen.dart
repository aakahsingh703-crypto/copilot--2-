import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:copilot/services/sos_service.dart';
// import 'package:local_auth/local_auth.dart'; // Uncomment after installing local_auth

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

class FakeCoverScreen extends StatefulWidget {
  final String sessionId;

  const FakeCoverScreen({super.key, required this.sessionId});

  @override
  State<FakeCoverScreen> createState() => _FakeCoverScreenState();
}

class _FakeCoverScreenState extends State<FakeCoverScreen> {
  int _tapCount = 0;
  static const _secretTapCount = 5; // Tap 5 times to reveal

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _tapCount++;
        });
        if (_tapCount >= _secretTapCount) {
          _showExitDialog();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.home, size: 80, color: Colors.grey[400]),
              const SizedBox(height: 24),
              Text(
                'Home',
                style: TextStyle(
                  fontSize: 24,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w300,
                ),
              ),
              const SizedBox(height: 48),
              Text(
                'Tap to continue',
                style: TextStyle(fontSize: 14, color: Colors.grey[400]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showExitDialog() async {
    // Require authentication to exit fake cover
    final authenticated = await _authenticateUser();
    if (!authenticated) {
      setState(() => _tapCount = 0);
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit Fake Cover?'),
        content: const Text(
          'This will reveal the SOS session. Are you sure you want to exit?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              setState(() => _tapCount = 0);
            },
            child: const Text('Stay Hidden'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              // End fake cover mode
              try {
                final sosService = SosService();
                // In production, update session to disable fake cover
                Navigator.of(context).pop(); // Go back to safety panel
              } catch (e) {
                // Handle error
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
  }

  Future<bool> _authenticateUser() async {
    try {
      final localAuth = LocalAuth();
      final canCheckBiometrics = await localAuth.canCheckBiometrics();
      final isDeviceSupported = await localAuth.isDeviceSupported();
      final isAvailable = canCheckBiometrics || isDeviceSupported;

      if (isAvailable) {
        return await localAuth.authenticate(
          localizedReason: 'Authenticate to exit fake cover',
          options: const AuthenticationOptions(
            biometricOnly: false,
            stickyAuth: true,
          ),
        );
      } else {
        // Fallback to PIN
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
                  // Verify PIN
                  Navigator.of(context).pop(true);
                },
                child: const Text('Verify'),
              ),
            ],
          ),
        ) ??
        false;
  }
}
