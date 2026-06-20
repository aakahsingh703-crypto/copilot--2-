import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:copilot/screens/safety/sos_activation_screen.dart';

class SosButton extends StatefulWidget {
  final String rideId;
  final bool isSilentMode;
  final VoidCallback? onLongPress;

  const SosButton({
    super.key,
    required this.rideId,
    this.isSilentMode = false,
    this.onLongPress,
  });

  @override
  State<SosButton> createState() => _SosButtonState();
}

class _SosButtonState extends State<SosButton>
    with SingleTickerProviderStateMixin {
  bool _isPressed = false;
  late AnimationController _pulseController;
  DateTime? _pressStartTime;
  static const _longPressDuration = Duration(milliseconds: 1500);

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _handlePressStart() {
    setState(() {
      _isPressed = true;
      _pressStartTime = DateTime.now();
    });
    HapticFeedback.mediumImpact();
  }

  void _handlePressEnd([LongPressEndDetails? details]) {
    final pressDuration = _pressStartTime != null
        ? DateTime.now().difference(_pressStartTime!)
        : Duration.zero;

    setState(() {
      _isPressed = false;
    });

    if (pressDuration >= _longPressDuration) {
      // Long press confirmed - activate SOS
      HapticFeedback.heavyImpact();
      _activateSOS();
    } else {
      // Short press - show confirmation dialog
      _showConfirmationDialog();
    }
  }

  void _activateSOS() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SosActivationScreen(
          rideId: widget.rideId,
          isSilentMode: widget.isSilentMode,
        ),
      ),
    );
  }

  void _showConfirmationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.sos, color: Colors.red, size: 28),
            SizedBox(width: 8),
            Text('Activate SOS?'),
          ],
        ),
        content: const Text(
          'Hold the SOS button for 1.5 seconds to activate emergency alert. This will notify your trusted contacts and send your location.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _activateSOS();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Activate'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: (_) => _handlePressStart(),
      onLongPressEnd: _handlePressEnd,
      onLongPressUp: _handlePressEnd,
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          final scale = _isPressed
              ? 0.9
              : 1.0 + (_pulseController.value * 0.1); // Subtle pulse

          return Transform.scale(
            scale: scale,
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.red,
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withOpacity(0.4),
                    blurRadius: _isPressed ? 10 : 20,
                    spreadRadius: _isPressed ? 2 : 5,
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _showConfirmationDialog,
                  borderRadius: BorderRadius.circular(35),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.sos, color: Colors.white, size: 32),
                        if (_isPressed) ...[
                          const SizedBox(height: 4),
                          SizedBox(
                            width: 40,
                            child: LinearProgressIndicator(
                              backgroundColor: Colors.white.withOpacity(0.3),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                              minHeight: 2,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
