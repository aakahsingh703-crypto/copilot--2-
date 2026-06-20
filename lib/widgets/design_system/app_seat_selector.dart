import 'package:flutter/material.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/widgets/design_system/app_card.dart';

/// Seat selector component matching the design reference
class AppSeatSelector extends StatelessWidget {
  final int selectedSeats;
  final ValueChanged<int> onSeatSelected;
  final int maxSeats;

  const AppSeatSelector({
    super.key,
    required this.selectedSeats,
    required this.onSeatSelected,
    this.maxSeats = 4,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Seats Available', style: AppTypography.titleMedium),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(
              maxSeats,
              (index) => _SeatButton(
                number: index + 1,
                isSelected: selectedSeats == index + 1,
                onTap: () => onSeatSelected(index + 1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SeatButton extends StatelessWidget {
  final int number;
  final bool isSelected;
  final VoidCallback onTap;

  const _SeatButton({
    required this.number,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryGreen
              : AppColors.backgroundPastel,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: isSelected ? AppColors.primaryGreen : AppColors.borderLight,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Center(
          child: Text(
            '$number',
            style: AppTypography.titleMedium.copyWith(
              color: isSelected ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
