import 'package:flutter/material.dart';
import 'package:copilot/theme/app_theme.dart';

/// Day selector for repeat rides matching the design reference
class AppDaySelector extends StatelessWidget {
  final List<int> selectedDays; // 1=Monday, 2=Tuesday, ..., 7=Sunday
  final ValueChanged<int> onDayToggled;

  const AppDaySelector({
    super.key,
    required this.selectedDays,
    required this.onDayToggled,
  });

  static const List<String> _dayLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(
        7,
        (index) => _DayChip(
          label: _dayLabels[index],
          dayNumber: index + 1,
          isSelected: selectedDays.contains(index + 1),
          onTap: () => onDayToggled(index + 1),
        ),
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  final String label;
  final int dayNumber;
  final bool isSelected;
  final VoidCallback onTap;

  const _DayChip({
    required this.label,
    required this.dayNumber,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: isSelected ? Colors.white : AppColors.textSecondary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
