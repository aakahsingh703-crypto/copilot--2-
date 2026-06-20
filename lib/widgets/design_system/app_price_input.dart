import 'package:flutter/material.dart';
import 'package:copilot/theme/app_theme.dart';

/// Price input component matching the design reference
class AppPriceInput extends StatelessWidget {
  final double? price;
  final String currency;
  final ValueChanged<double>? onPriceChanged;
  final ValueChanged<String>? onCurrencyChanged;
  final List<String> currencies;

  const AppPriceInput({
    super.key,
    this.price,
    this.currency = 'INR',
    this.onPriceChanged,
    this.onCurrencyChanged,
    this.currencies = const ['INR', 'USD', 'EUR'],
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: TextField(
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              hintText: '0.00',
              prefixText: '₹',
              prefixStyle: AppTypography.bodyLarge.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            style: AppTypography.bodyLarge,
            onChanged: (value) {
              final parsed = double.tryParse(value);
              if (parsed != null && onPriceChanged != null) {
                onPriceChanged!(parsed);
              }
            },
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: DropdownButton<String>(
              value: currency,
              isExpanded: true,
              underline: const SizedBox(),
              icon: const Icon(
                Icons.arrow_drop_down_rounded,
                color: AppColors.textSecondary,
              ),
              items: currencies.map((curr) {
                return DropdownMenuItem(
                  value: curr,
                  child: Text(curr, style: AppTypography.bodyMedium),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null && onCurrencyChanged != null) {
                  onCurrencyChanged!(value);
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}
