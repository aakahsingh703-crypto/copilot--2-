import 'package:flutter/material.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/widgets/design_system/app_card.dart';

/// Ride card component matching the design reference
class AppRideCard extends StatelessWidget {
  final String driverName;
  final String? driverPhotoUrl;
  final String carModel;
  final String fromLocation;
  final String toLocation;
  final String pickupTime;
  final String? arrivalTime;
  final String price;
  final int seatsAvailable;
  final String? distanceAway;
  final VoidCallback? onRequest;
  final VoidCallback? onCall;

  const AppRideCard({
    super.key,
    required this.driverName,
    this.driverPhotoUrl,
    required this.carModel,
    required this.fromLocation,
    required this.toLocation,
    required this.pickupTime,
    this.arrivalTime,
    required this.price,
    required this.seatsAvailable,
    this.distanceAway,
    this.onRequest,
    this.onCall,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Driver Info Row
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.backgroundPastel,
                backgroundImage:
                    driverPhotoUrl != null && driverPhotoUrl!.isNotEmpty
                    ? NetworkImage(driverPhotoUrl!)
                    : null,
                child: driverPhotoUrl == null || driverPhotoUrl!.isEmpty
                    ? Text(
                        driverName.isNotEmpty
                            ? driverName[0].toUpperCase()
                            : '?',
                        style: AppTypography.titleMedium.copyWith(
                          color: AppColors.primaryGreen,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(driverName, style: AppTypography.titleMedium),
                    const SizedBox(height: 2),
                    Text(carModel, style: AppTypography.bodySmall),
                  ],
                ),
              ),
              if (onCall != null)
                IconButton(
                  icon: const Icon(
                    Icons.phone_rounded,
                    color: AppColors.primaryGreen,
                  ),
                  onPressed: onCall,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Route Info
          Row(
            children: [
              Container(
                width: 4,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fromLocation,
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(toLocation, style: AppTypography.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Time and Price Row
          Row(
            children: [
              Icon(
                Icons.access_time_rounded,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(pickupTime, style: AppTypography.bodySmall),
              if (arrivalTime != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Text('→ $arrivalTime', style: AppTypography.bodySmall),
              ],
              const Spacer(),
              Text(
                price,
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.primaryGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Seats and Distance Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.backgroundPastel,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  '$seatsAvailable Seats',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.primaryGreen,
                  ),
                ),
              ),
              if (distanceAway != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(distanceAway!, style: AppTypography.bodySmall),
              ],
              const Spacer(),
              if (onRequest != null)
                SizedBox(
                  width: 100,
                  child: ElevatedButton(
                    onPressed: onRequest,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    child: const Text('Request'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
