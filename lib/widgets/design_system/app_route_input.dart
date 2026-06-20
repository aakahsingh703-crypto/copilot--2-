import 'package:flutter/material.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/widgets/design_system/app_card.dart';

/// Route input component with from/to fields connected by dotted line
class AppRouteInput extends StatelessWidget {
  final String? fromLabel;
  final String? toLabel;
  final String? fromValue;
  final String? toValue;
  final VoidCallback? onFromTap;
  final VoidCallback? onToTap;
  final VoidCallback? onAddStop;

  const AppRouteInput({
    super.key,
    this.fromLabel,
    this.toLabel,
    this.fromValue,
    this.toValue,
    this.onFromTap,
    this.onToTap,
    this.onAddStop,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          // From field
          _RouteField(
            label: fromLabel ?? 'From',
            value: fromValue,
            onTap: onFromTap,
            icon: Icons.radio_button_checked,
            iconColor: AppColors.primaryGreen,
          ),

          // Dotted line connector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: CustomPaint(
              painter: _DottedLinePainter(),
              child: const SizedBox(height: 24),
            ),
          ),

          // To field
          _RouteField(
            label: toLabel ?? 'To',
            value: toValue,
            onTap: onToTap,
            icon: Icons.location_on,
            iconColor: AppColors.error,
            trailing: onAddStop != null
                ? IconButton(
                    icon: const Icon(
                      Icons.add_circle_outline,
                      color: AppColors.primaryGreen,
                      size: 20,
                    ),
                    onPressed: onAddStop,
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

class _RouteField extends StatelessWidget {
  final String label;
  final String? value;
  final VoidCallback? onTap;
  final IconData icon;
  final Color iconColor;
  final Widget? trailing;

  const _RouteField({
    required this.label,
    this.value,
    this.onTap,
    required this.icon,
    required this.iconColor,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTypography.labelSmall),
                  const SizedBox(height: 4),
                  Text(
                    value ?? 'Select location',
                    style: value != null
                        ? AppTypography.bodyMedium
                        : AppTypography.bodyMedium.copyWith(
                            color: AppColors.textTertiary,
                          ),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class _DottedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.borderLight
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const dashWidth = 4.0;
    const dashSpace = 3.0;
    double startY = 0;

    while (startY < size.height) {
      canvas.drawLine(
        Offset(size.width / 2, startY),
        Offset(size.width / 2, startY + dashWidth),
        paint,
      );
      startY += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
