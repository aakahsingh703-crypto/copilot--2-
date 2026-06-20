import 'package:flutter/material.dart';

enum SafetyBadgeType {
  governmentId,
  drivingLicense,
  emailVerified,
  phoneVerified,
}

class SafetyBadgeWidget extends StatelessWidget {
  final SafetyBadgeType badgeType;
  final bool isVerified;
  final double size;

  const SafetyBadgeWidget({
    super.key,
    required this.badgeType,
    this.isVerified = false,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVerified) return const SizedBox.shrink();

    IconData icon;
    Color color;
    String tooltip;

    switch (badgeType) {
      case SafetyBadgeType.governmentId:
        icon = Icons.badge;
        color = Colors.blue;
        tooltip = 'Government ID Verified';
        break;
      case SafetyBadgeType.drivingLicense:
        icon = Icons.drive_eta;
        color = Colors.green;
        tooltip = 'Driving License Verified';
        break;
      case SafetyBadgeType.emailVerified:
        icon = Icons.email;
        color = Colors.orange;
        tooltip = 'Email Verified';
        break;
      case SafetyBadgeType.phoneVerified:
        icon = Icons.phone;
        color = Colors.purple;
        tooltip = 'Phone Verified';
        break;
    }

    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 1.5),
        ),
        child: Icon(icon, size: size, color: color),
      ),
    );
  }
}

class SafetyBadgeRow extends StatelessWidget {
  final bool governmentIdVerified;
  final bool drivingLicenseVerified;
  final bool emailVerified;
  final bool phoneVerified;

  const SafetyBadgeRow({
    super.key,
    this.governmentIdVerified = false,
    this.drivingLicenseVerified = false,
    this.emailVerified = false,
    this.phoneVerified = false,
  });

  @override
  Widget build(BuildContext context) {
    final badges = <Widget>[];

    if (governmentIdVerified) {
      badges.add(
        SafetyBadgeWidget(
          badgeType: SafetyBadgeType.governmentId,
          isVerified: true,
        ),
      );
    }
    if (drivingLicenseVerified) {
      badges.add(const SizedBox(width: 8));
      badges.add(
        SafetyBadgeWidget(
          badgeType: SafetyBadgeType.drivingLicense,
          isVerified: true,
        ),
      );
    }
    if (emailVerified) {
      badges.add(const SizedBox(width: 8));
      badges.add(
        SafetyBadgeWidget(
          badgeType: SafetyBadgeType.emailVerified,
          isVerified: true,
        ),
      );
    }
    if (phoneVerified) {
      badges.add(const SizedBox(width: 8));
      badges.add(
        SafetyBadgeWidget(
          badgeType: SafetyBadgeType.phoneVerified,
          isVerified: true,
        ),
      );
    }

    if (badges.isEmpty) {
      return const SizedBox.shrink();
    }

    return Row(mainAxisSize: MainAxisSize.min, children: badges);
  }
}
