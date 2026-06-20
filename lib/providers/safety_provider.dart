import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/services/emergency_contact_service.dart';
import 'package:copilot/services/safety_link_service.dart';

final emergencyContactServiceProvider = Provider<EmergencyContactService>(
  (ref) => EmergencyContactService(),
);

final safetyLinkServiceProvider = Provider<SafetyLinkService>(
  (ref) => SafetyLinkService(),
);
