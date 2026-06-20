import 'package:flutter/material.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:intl/intl.dart';

/// Date and time picker component matching the design reference
class AppDateTimePicker extends StatelessWidget {
  final DateTime? selectedDate;
  final TimeOfDay? selectedTime;
  final ValueChanged<DateTime>? onDateSelected;
  final ValueChanged<TimeOfDay>? onTimeSelected;
  final String? dateLabel;
  final String? timeLabel;

  const AppDateTimePicker({
    super.key,
    this.selectedDate,
    this.selectedTime,
    this.onDateSelected,
    this.onTimeSelected,
    this.dateLabel,
    this.timeLabel,
  });

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryGreen,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && onDateSelected != null) {
      onDateSelected!(picked);
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: selectedTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryGreen,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && onTimeSelected != null) {
      onTimeSelected!(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _DateTimeField(
            label: dateLabel ?? 'Date',
            value: selectedDate != null
                ? DateFormat('EEE, d MMM').format(selectedDate!)
                : null,
            icon: Icons.calendar_today_rounded,
            onTap: () => _selectDate(context),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _DateTimeField(
            label: timeLabel ?? 'Time',
            value: selectedTime != null ? selectedTime!.format(context) : null,
            icon: Icons.access_time_rounded,
            onTap: () => _selectTime(context),
          ),
        ),
      ],
    );
  }
}

class _DateTimeField extends StatelessWidget {
  final String label;
  final String? value;
  final IconData icon;
  final VoidCallback onTap;

  const _DateTimeField({
    required this.label,
    this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryGreen, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTypography.labelSmall),
                  const SizedBox(height: 4),
                  Text(
                    value ?? 'Select',
                    style: value != null
                        ? AppTypography.bodyMedium
                        : AppTypography.bodyMedium.copyWith(
                            color: AppColors.textTertiary,
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
