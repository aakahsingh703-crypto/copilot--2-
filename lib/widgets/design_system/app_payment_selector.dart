import 'package:flutter/material.dart';
import 'package:copilot/theme/app_theme.dart';

/// Payment method selector matching the design reference
class AppPaymentSelector extends StatelessWidget {
  final String selectedMethod;
  final ValueChanged<String> onMethodSelected;
  final List<String> methods;

  const AppPaymentSelector({
    super.key,
    required this.selectedMethod,
    required this.onMethodSelected,
    this.methods = const ['Cash', 'Cards', 'Paypal'],
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: methods.map((method) {
        final isSelected = selectedMethod == method;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: GestureDetector(
              onTap: () => onMethodSelected(method),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primaryGreen
                      : AppColors.backgroundPastel,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryGreen
                        : AppColors.borderLight,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Center(
                  child: Text(
                    method,
                    style: AppTypography.labelMedium.copyWith(
                      color: isSelected ? Colors.white : AppColors.textPrimary,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
