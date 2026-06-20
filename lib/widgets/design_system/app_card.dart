import 'package:flutter/material.dart';
import 'package:copilot/theme/app_theme.dart';

/// Modern reusable card component with theme awareness
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final Color? backgroundColor;
  final double? borderRadius;
  final List<BoxShadow>? shadows;
  final VoidCallback? onTap;
  final Border? border;
  final bool useThemeColors;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.backgroundColor,
    this.borderRadius,
    this.shadows,
    this.onTap,
    this.border,
    this.useThemeColors = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = useThemeColors
        ? (isDark ? AppColorsDark.cardDark : AppColors.cardWhite)
        : (backgroundColor ?? AppColors.cardWhite);
    final cardShadows = useThemeColors && isDark
        ? AppShadows.cardShadowDark
        : (shadows ?? AppShadows.cardShadow);

    final card = Container(
      margin: margin ?? EdgeInsets.zero,
      padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(borderRadius ?? AppRadius.md),
        boxShadow: cardShadows,
        border: border,
      ),
      child: child,
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius ?? AppRadius.md),
          child: card,
        ),
      );
    }

    return card;
  }
}
