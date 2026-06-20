import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PreTripSafetyCheckScreen extends ConsumerStatefulWidget {
  final VoidCallback onComplete;
  final bool isDriver;

  const PreTripSafetyCheckScreen({
    super.key,
    required this.onComplete,
    this.isDriver = false,
  });

  @override
  ConsumerState<PreTripSafetyCheckScreen> createState() =>
      _PreTripSafetyCheckScreenState();
}

class _PreTripSafetyCheckScreenState
    extends ConsumerState<PreTripSafetyCheckScreen> {
  final List<bool> _acknowledgedTips = List.filled(5, false);

  List<String> get _safetyTips {
    if (widget.isDriver) {
      return [
        'Verify passenger identity matches booking details',
        'Confirm pickup location is safe and well-lit',
        'Ensure vehicle is in good condition and fueled',
        'Keep personal information private',
        'Share trip details with a trusted contact',
      ];
    } else {
      return [
        'Verify vehicle plate number matches booking',
        'Confirm driver identity matches profile photo',
        'Use secure, well-lit pickup points',
        'Always wear your seatbelt',
        'Share trip details with a trusted contact',
      ];
    }
  }

  bool get _allAcknowledged => _acknowledgedTips.every((ack) => ack);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return WillPopScope(
      onWillPop: () async => false, // Prevent back button
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pre-Trip Safety Check'),
          automaticallyImplyLeading: false,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.shield, size: 64, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                'Safety First!',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Please review these safety tips before your trip',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ...List.generate(
                _safetyTips.length,
                (index) => _buildSafetyTipCard(
                  theme,
                  tip: _safetyTips[index],
                  index: index,
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _allAcknowledged ? _completeCheck : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('I Understand - Start Trip'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSafetyTipCard(
    ThemeData theme, {
    required String tip,
    required int index,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: CheckboxListTile(
        value: _acknowledgedTips[index],
        onChanged: (value) {
          setState(() {
            _acknowledgedTips[index] = value ?? false;
          });
        },
        title: Text(tip),
        controlAffinity: ListTileControlAffinity.leading,
        activeColor: theme.colorScheme.primary,
      ),
    );
  }

  void _completeCheck() {
    // Log safety check completion
    // In production, save to Firestore
    widget.onComplete();
    Navigator.of(context).pop();
  }
}
