import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Modern Design System Colors - Light Mode
class AppColors {
  // Primary Green Palette (Modern & Vibrant)
  static const primaryGreen = Color(0xFF10B981); // Modern green (like Uber)
  static const primaryGreenLight = Color(0xFF34D399); // Lighter green
  static const primaryGreenDark = Color(0xFF059669); // Darker green
  static const primaryGreenTint = Color(0xFFD1FAE5); // Light tint for backgrounds
  
  // Background Colors (Light Mode)
  static const backgroundLight = Color(0xFFF9FAFB); // Off-white (calm)
  static const backgroundPastel = Color(0xFFF3F4F6); // Very light gray
  static const cardWhite = Color(0xFFFFFFFF);
  static const surfaceElevated = Color(0xFFFFFFFF);
  
  // Text Colors (Light Mode)
  static const textPrimary = Color(0xFF111827); // Near black (better contrast)
  static const textSecondary = Color(0xFF6B7280); // Medium gray
  static const textTertiary = Color(0xFF9CA3AF); // Light gray
  static const textDisabled = Color(0xFFD1D5DB); // Disabled text
  
  // Accent Colors
  static const accentTeal = Color(0xFF06B6D4); // Cyan/Teal
  static const accentBlue = Color(0xFF3B82F6); // Blue
  
  // State Colors
  static const success = Color(0xFF10B981);
  static const error = Color(0xFFEF4444);
  static const warning = Color(0xFFF59E0B);
  static const info = Color(0xFF3B82F6);
  
  // Border & Divider
  static const borderLight = Color(0xFFE5E7EB);
  static const divider = Color(0xFFE5E7EB);
  static const borderFocus = Color(0xFF10B981);
  
  // Shadows (Light Mode)
  static const shadowLight = Color(0x0D000000); // Subtle shadow
  static const shadowMedium = Color(0x1A000000); // Medium shadow
  static const shadowHeavy = Color(0x33000000); // Heavy shadow
}

/// Modern Design System Colors - Dark Mode
class AppColorsDark {
  // Primary Green Palette (Dark Mode - Slightly neon)
  static const primaryGreen = Color(0xFF10B981); // Bright green for dark mode
  static const primaryGreenLight = Color(0xFF34D399);
  static const primaryGreenDark = Color(0xFF059669);
  static const primaryGreenTint = Color(0xFF064E3B); // Dark tint
  
  // Background Colors (Dark Mode)
  static const backgroundDark = Color(0xFF121212); // Base dark
  static const backgroundElevated = Color(0xFF1E1E1E); // Elevated dark
  static const backgroundSurface = Color(0xFF2A2A2A); // Surface dark
  static const cardDark = Color(0xFF1E1E1E);
  
  // Text Colors (Dark Mode)
  static const textPrimary = Color(0xFFF9FAFB); // Near white (not pure white)
  static const textSecondary = Color(0xFFD1D5DB); // Light gray
  static const textTertiary = Color(0xFF9CA3AF); // Medium gray
  static const textDisabled = Color(0xFF6B7280); // Disabled
  
  // Accent Colors (Dark Mode)
  static const accentTeal = Color(0xFF22D3EE); // Brighter teal
  static const accentBlue = Color(0xFF60A5FA); // Brighter blue
  
  // State Colors (Dark Mode)
  static const success = Color(0xFF34D399); // Brighter green
  static const error = Color(0xFFF87171); // Softer red
  static const warning = Color(0xFFFBBF24); // Brighter amber
  static const info = Color(0xFF60A5FA); // Brighter blue
  
  // Border & Divider (Dark Mode)
  static const borderDark = Color(0xFF374151); // Dark border
  static const divider = Color(0xFF374151);
  static const borderFocus = Color(0xFF10B981); // Green focus
  
  // Shadows (Dark Mode - minimal)
  static const shadowLight = Color(0x40000000); // Dark shadow
  static const shadowMedium = Color(0x60000000);
  static const shadowHeavy = Color(0x80000000);
}

/// Unified Spacing System (4-8-12-16 scale)
class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double xxxl = 48.0;
}

/// Modern Border Radius System
class AppRadius {
  static const double xs = 6.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double circular = 999.0; // Fully rounded
}

/// Refined Shadow System
class AppShadows {
  // Light Mode Shadows
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: AppColors.shadowLight,
      blurRadius: 8,
      offset: const Offset(0, 2),
      spreadRadius: 0,
    ),
  ];
  
  static List<BoxShadow> get cardShadowMedium => [
    BoxShadow(
      color: AppColors.shadowMedium,
      blurRadius: 12,
      offset: const Offset(0, 4),
      spreadRadius: 0,
    ),
  ];
  
  static List<BoxShadow> get cardShadowLarge => [
    BoxShadow(
      color: AppColors.shadowHeavy,
      blurRadius: 20,
      offset: const Offset(0, 8),
      spreadRadius: -2,
    ),
  ];
  
  static List<BoxShadow> get floatingButtonShadow => [
    BoxShadow(
      color: AppColors.shadowHeavy,
      blurRadius: 24,
      offset: const Offset(0, 8),
      spreadRadius: 0,
    ),
  ];
  
  static List<BoxShadow> get bottomNavShadow => [
    BoxShadow(
      color: AppColors.shadowMedium,
      blurRadius: 16,
      offset: const Offset(0, -4),
      spreadRadius: 0,
    ),
  ];
  
  // Dark Mode Shadows (minimal)
  static List<BoxShadow> get cardShadowDark => [
    BoxShadow(
      color: AppColorsDark.shadowLight,
      blurRadius: 8,
      offset: const Offset(0, 2),
      spreadRadius: 0,
    ),
  ];
  
  static List<BoxShadow> get floatingButtonShadowDark => [
    BoxShadow(
      color: AppColorsDark.shadowHeavy,
      blurRadius: 20,
      offset: const Offset(0, 6),
      spreadRadius: 0,
    ),
  ];
}

/// Modern Typography System
class AppTypography {
  // Display Styles
  static TextStyle get displayLarge => GoogleFonts.inter(
    fontSize: 32,
    fontWeight: FontWeight.bold,
    letterSpacing: -0.5,
    height: 1.2,
  );
  
  static TextStyle get displayMedium => GoogleFonts.inter(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    letterSpacing: -0.5,
    height: 1.2,
  );
  
  static TextStyle get displaySmall => GoogleFonts.inter(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    height: 1.3,
  );
  
  // Headline Styles
  static TextStyle get headlineLarge => GoogleFonts.inter(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    height: 1.3,
  );
  
  static TextStyle get headlineMedium => GoogleFonts.inter(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    height: 1.4,
  );
  
  static TextStyle get headlineSmall => GoogleFonts.inter(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    height: 1.4,
  );
  
  // Title Styles
  static TextStyle get titleLarge => GoogleFonts.inter(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.4,
  );
  
  static TextStyle get titleMedium => GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.4,
  );
  
  static TextStyle get titleSmall => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    height: 1.4,
  );
  
  // Body Styles
  static TextStyle get bodyLarge => GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.normal,
    letterSpacing: 0,
    height: 1.5,
  );
  
  static TextStyle get bodyMedium => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.normal,
    letterSpacing: 0,
    height: 1.5,
  );
  
  static TextStyle get bodySmall => GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    letterSpacing: 0.1,
    height: 1.5,
  );
  
  // Label Styles
  static TextStyle get labelLarge => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
    height: 1.4,
  );
  
  static TextStyle get labelMedium => GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
    height: 1.4,
  );
  
  static TextStyle get labelSmall => GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.3,
    height: 1.4,
  );
}

/// Animation Durations
class AppAnimations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 350);
  static const Duration verySlow = Duration(milliseconds: 500);
  
  static const Curve defaultCurve = Curves.easeInOutCubic;
  static const Curve entranceCurve = Curves.easeOutCubic;
  static const Curve exitCurve = Curves.easeInCubic;
}

/// Light Theme
ThemeData get appLightTheme => ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  
  // Color Scheme
  colorScheme: ColorScheme.light(
    primary: AppColors.primaryGreen,
    onPrimary: Colors.white,
    secondary: AppColors.accentTeal,
    onSecondary: Colors.white,
    tertiary: AppColors.accentBlue,
    onTertiary: Colors.white,
    surface: AppColors.cardWhite,
    onSurface: AppColors.textPrimary,
    surfaceContainerHighest: AppColors.surfaceElevated,
    surfaceContainerHigh: AppColors.cardWhite,
    surfaceContainer: AppColors.backgroundPastel,
    surfaceContainerLow: AppColors.backgroundLight,
    surfaceContainerLowest: AppColors.backgroundLight,
    background: AppColors.backgroundLight,
    onBackground: AppColors.textPrimary,
    error: AppColors.error,
    onError: Colors.white,
    outline: AppColors.borderLight,
    outlineVariant: AppColors.borderLight,
    shadow: AppColors.shadowMedium,
    scrim: AppColors.shadowHeavy,
  ),
  
  scaffoldBackgroundColor: AppColors.backgroundLight,
  
  // AppBar Theme
  appBarTheme: AppBarTheme(
    backgroundColor: AppColors.cardWhite,
    foregroundColor: AppColors.textPrimary,
    elevation: 0,
    centerTitle: false,
    titleTextStyle: AppTypography.titleLarge.copyWith(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w700,
    ),
    iconTheme: const IconThemeData(
      color: AppColors.textPrimary,
      size: 24,
    ),
    surfaceTintColor: Colors.transparent,
    shadowColor: AppColors.shadowLight,
  ),
  
  // Card Theme
  cardTheme: CardThemeData(
    color: AppColors.cardWhite,
    elevation: 0,
    shadowColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      side: BorderSide.none,
    ),
    margin: EdgeInsets.zero,
  ),
  
  // Elevated Button Theme
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primaryGreen,
      foregroundColor: Colors.white,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.lg,
      ),
      textStyle: AppTypography.labelLarge.copyWith(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    ).copyWith(
      elevation: MaterialStateProperty.resolveWith<double>(
        (Set<MaterialState> states) {
          if (states.contains(MaterialState.disabled)) return 0;
          if (states.contains(MaterialState.pressed)) return 0;
          if (states.contains(MaterialState.hovered)) return 2;
          return 0;
        },
      ),
    ),
  ),
  
  // Filled Button Theme
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.primaryGreen,
      foregroundColor: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.lg,
      ),
      textStyle: AppTypography.labelLarge.copyWith(
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
    ),
  ),
  
  // Outlined Button Theme
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.textPrimary,
      side: const BorderSide(
        color: AppColors.borderLight,
        width: 1.5,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.lg,
      ),
      textStyle: AppTypography.labelLarge.copyWith(
        fontWeight: FontWeight.w600,
      ),
    ).copyWith(
      side: MaterialStateBorderSide.resolveWith(
        (Set<MaterialState> states) {
          if (states.contains(MaterialState.focused)) {
            return const BorderSide(color: AppColors.primaryGreen, width: 2);
          }
          return const BorderSide(color: AppColors.borderLight, width: 1.5);
        },
      ),
    ),
  ),
  
  // Text Button Theme
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.primaryGreen,
      textStyle: AppTypography.labelLarge.copyWith(
        color: AppColors.primaryGreen,
        fontWeight: FontWeight.w600,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    ),
  ),
  
  // Input Decoration Theme
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AppColors.cardWhite,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(
        color: AppColors.borderLight,
        width: 1.5,
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(
        color: AppColors.borderLight,
        width: 1.5,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(
        color: AppColors.primaryGreen,
        width: 2,
      ),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(
        color: AppColors.error,
        width: 1.5,
      ),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(
        color: AppColors.error,
        width: 2,
      ),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(
        color: AppColors.borderLight,
        width: 1.5,
      ),
    ),
    hintStyle: AppTypography.bodyMedium.copyWith(
      color: AppColors.textTertiary,
    ),
    labelStyle: AppTypography.labelMedium,
    errorStyle: AppTypography.bodySmall.copyWith(
      color: AppColors.error,
    ),
  ),
  
  // Text Theme
  textTheme: TextTheme(
    displayLarge: AppTypography.displayLarge.copyWith(color: AppColors.textPrimary),
    displayMedium: AppTypography.displayMedium.copyWith(color: AppColors.textPrimary),
    displaySmall: AppTypography.displaySmall.copyWith(color: AppColors.textPrimary),
    headlineLarge: AppTypography.headlineLarge.copyWith(color: AppColors.textPrimary),
    headlineMedium: AppTypography.headlineMedium.copyWith(color: AppColors.textPrimary),
    headlineSmall: AppTypography.headlineSmall.copyWith(color: AppColors.textPrimary),
    titleLarge: AppTypography.titleLarge.copyWith(color: AppColors.textPrimary),
    titleMedium: AppTypography.titleMedium.copyWith(color: AppColors.textPrimary),
    titleSmall: AppTypography.titleSmall.copyWith(color: AppColors.textPrimary),
    bodyLarge: AppTypography.bodyLarge.copyWith(color: AppColors.textPrimary),
    bodyMedium: AppTypography.bodyMedium.copyWith(color: AppColors.textPrimary),
    bodySmall: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
    labelLarge: AppTypography.labelLarge.copyWith(color: AppColors.textPrimary),
    labelMedium: AppTypography.labelMedium.copyWith(color: AppColors.textSecondary),
    labelSmall: AppTypography.labelSmall.copyWith(color: AppColors.textTertiary),
  ),
  
  // Divider Theme
  dividerTheme: const DividerThemeData(
    color: AppColors.divider,
    thickness: 1,
    space: 1,
  ),
  
  // Icon Theme
  iconTheme: const IconThemeData(
    color: AppColors.textSecondary,
    size: 24,
  ),
  
  // Floating Action Button Theme
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: AppColors.primaryGreen,
    foregroundColor: Colors.white,
    elevation: 4,
    highlightElevation: 6,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.circular),
    ),
  ),
  
  // Bottom Navigation Bar Theme
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: AppColors.cardWhite,
    selectedItemColor: AppColors.primaryGreen,
    unselectedItemColor: AppColors.textTertiary,
    selectedLabelStyle: AppTypography.labelSmall.copyWith(
      fontWeight: FontWeight.w600,
    ),
    unselectedLabelStyle: AppTypography.labelSmall,
    type: BottomNavigationBarType.fixed,
    elevation: 8,
    showSelectedLabels: true,
    showUnselectedLabels: true,
  ),
  
  // Chip Theme
  chipTheme: ChipThemeData(
    backgroundColor: AppColors.backgroundPastel,
    selectedColor: AppColors.primaryGreenTint,
    disabledColor: AppColors.backgroundPastel,
    labelStyle: AppTypography.labelMedium,
    secondaryLabelStyle: AppTypography.labelMedium.copyWith(
      color: AppColors.primaryGreen,
    ),
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.xs,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.circular),
      side: BorderSide.none,
    ),
    side: BorderSide.none,
  ),
  
  // Switch Theme
  switchTheme: SwitchThemeData(
    thumbColor: MaterialStateProperty.resolveWith<Color>(
      (Set<MaterialState> states) {
        if (states.contains(MaterialState.disabled)) {
          return AppColors.textDisabled;
        }
        if (states.contains(MaterialState.selected)) {
          return AppColors.primaryGreen;
        }
        return AppColors.textTertiary;
      },
    ),
    trackColor: MaterialStateProperty.resolveWith<Color>(
      (Set<MaterialState> states) {
        if (states.contains(MaterialState.selected)) {
          return AppColors.primaryGreenTint;
        }
        return AppColors.backgroundPastel;
      },
    ),
  ),
  
  // Checkbox Theme
  checkboxTheme: CheckboxThemeData(
    fillColor: MaterialStateProperty.resolveWith<Color>(
      (Set<MaterialState> states) {
        if (states.contains(MaterialState.selected)) {
          return AppColors.primaryGreen;
        }
        return Colors.transparent;
      },
    ),
    checkColor: MaterialStateProperty.all(Colors.white),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.xs),
    ),
  ),
  
  // Progress Indicator Theme
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: AppColors.primaryGreen,
    linearTrackColor: AppColors.backgroundPastel,
    circularTrackColor: AppColors.backgroundPastel,
  ),
  
  // Dialog Theme
  dialogTheme: DialogThemeData(
    backgroundColor: AppColors.cardWhite,
    elevation: 8,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.xl),
    ),
    titleTextStyle: AppTypography.headlineMedium.copyWith(
      color: AppColors.textPrimary,
    ),
    contentTextStyle: AppTypography.bodyMedium.copyWith(
      color: AppColors.textSecondary,
    ),
  ),
  
  // Bottom Sheet Theme
  bottomSheetTheme: BottomSheetThemeData(
    backgroundColor: AppColors.cardWhite,
    elevation: 8,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.xl),
      ),
    ),
    modalElevation: 8,
    clipBehavior: Clip.antiAlias,
  ),
  
  // Snackbar Theme
  snackBarTheme: SnackBarThemeData(
    backgroundColor: AppColors.textPrimary,
    contentTextStyle: AppTypography.bodyMedium.copyWith(
      color: Colors.white,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    ),
    behavior: SnackBarBehavior.floating,
    elevation: 4,
  ),
  
  // List Tile Theme
  listTileTheme: ListTileThemeData(
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.sm,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    ),
    iconColor: AppColors.textSecondary,
  ),
  
  // Page Transitions
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    },
  ),
);

/// Dark Theme
ThemeData get appDarkTheme => ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  
  // Color Scheme
  colorScheme: ColorScheme.dark(
    primary: AppColorsDark.primaryGreen,
    onPrimary: AppColorsDark.textPrimary,
    secondary: AppColorsDark.accentTeal,
    onSecondary: AppColorsDark.textPrimary,
    tertiary: AppColorsDark.accentBlue,
    onTertiary: AppColorsDark.textPrimary,
    surface: AppColorsDark.cardDark,
    onSurface: AppColorsDark.textPrimary,
    surfaceContainerHighest: AppColorsDark.backgroundSurface,
    surfaceContainerHigh: AppColorsDark.backgroundElevated,
    surfaceContainer: AppColorsDark.backgroundElevated,
    surfaceContainerLow: AppColorsDark.backgroundDark,
    surfaceContainerLowest: AppColorsDark.backgroundDark,
    background: AppColorsDark.backgroundDark,
    onBackground: AppColorsDark.textPrimary,
    error: AppColorsDark.error,
    onError: AppColorsDark.textPrimary,
    outline: AppColorsDark.borderDark,
    outlineVariant: AppColorsDark.borderDark,
    shadow: AppColorsDark.shadowMedium,
    scrim: AppColorsDark.shadowHeavy,
  ),
  
  scaffoldBackgroundColor: AppColorsDark.backgroundDark,
  
  // AppBar Theme
  appBarTheme: AppBarTheme(
    backgroundColor: AppColorsDark.backgroundElevated,
    foregroundColor: AppColorsDark.textPrimary,
    elevation: 0,
    centerTitle: false,
    titleTextStyle: AppTypography.titleLarge.copyWith(
      color: AppColorsDark.textPrimary,
      fontWeight: FontWeight.w700,
    ),
    iconTheme: IconThemeData(
      color: AppColorsDark.textPrimary,
      size: 24,
    ),
    surfaceTintColor: Colors.transparent,
    shadowColor: AppColorsDark.shadowLight,
  ),
  
  // Card Theme
  cardTheme: CardThemeData(
    color: AppColorsDark.cardDark,
    elevation: 0,
    shadowColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      side: BorderSide.none,
    ),
    margin: EdgeInsets.zero,
  ),
  
  // Elevated Button Theme
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColorsDark.primaryGreen,
      foregroundColor: AppColorsDark.textPrimary,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.lg,
      ),
      textStyle: AppTypography.labelLarge.copyWith(
        color: AppColorsDark.textPrimary,
        fontWeight: FontWeight.w600,
      ),
    ).copyWith(
      elevation: MaterialStateProperty.resolveWith<double>(
        (Set<MaterialState> states) {
          if (states.contains(MaterialState.disabled)) return 0;
          if (states.contains(MaterialState.pressed)) return 0;
          if (states.contains(MaterialState.hovered)) return 2;
          return 0;
        },
      ),
    ),
  ),
  
  // Filled Button Theme
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: AppColorsDark.primaryGreen,
      foregroundColor: AppColorsDark.textPrimary,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.lg,
      ),
      textStyle: AppTypography.labelLarge.copyWith(
        color: AppColorsDark.textPrimary,
        fontWeight: FontWeight.w600,
      ),
    ),
  ),
  
  // Outlined Button Theme
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColorsDark.textPrimary,
      side: BorderSide(
        color: AppColorsDark.borderDark,
        width: 1.5,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.lg,
      ),
      textStyle: AppTypography.labelLarge.copyWith(
        fontWeight: FontWeight.w600,
      ),
    ).copyWith(
      side: MaterialStateBorderSide.resolveWith(
        (Set<MaterialState> states) {
          if (states.contains(MaterialState.focused)) {
            return BorderSide(color: AppColorsDark.primaryGreen, width: 2);
          }
          return BorderSide(color: AppColorsDark.borderDark, width: 1.5);
        },
      ),
    ),
  ),
  
  // Text Button Theme
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColorsDark.primaryGreen,
      textStyle: AppTypography.labelLarge.copyWith(
        color: AppColorsDark.primaryGreen,
        fontWeight: FontWeight.w600,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    ),
  ),
  
  // Input Decoration Theme
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AppColorsDark.cardDark,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: BorderSide(
        color: AppColorsDark.borderDark,
        width: 1.5,
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: BorderSide(
        color: AppColorsDark.borderDark,
        width: 1.5,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: BorderSide(
        color: AppColorsDark.primaryGreen,
        width: 2,
      ),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: BorderSide(
        color: AppColorsDark.error,
        width: 1.5,
      ),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: BorderSide(
        color: AppColorsDark.error,
        width: 2,
      ),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: BorderSide(
        color: AppColorsDark.borderDark,
        width: 1.5,
      ),
    ),
    hintStyle: AppTypography.bodyMedium.copyWith(
      color: AppColorsDark.textTertiary,
    ),
    labelStyle: AppTypography.labelMedium.copyWith(
      color: AppColorsDark.textSecondary,
    ),
    errorStyle: AppTypography.bodySmall.copyWith(
      color: AppColorsDark.error,
    ),
  ),
  
  // Text Theme
  textTheme: TextTheme(
    displayLarge: AppTypography.displayLarge.copyWith(color: AppColorsDark.textPrimary),
    displayMedium: AppTypography.displayMedium.copyWith(color: AppColorsDark.textPrimary),
    displaySmall: AppTypography.displaySmall.copyWith(color: AppColorsDark.textPrimary),
    headlineLarge: AppTypography.headlineLarge.copyWith(color: AppColorsDark.textPrimary),
    headlineMedium: AppTypography.headlineMedium.copyWith(color: AppColorsDark.textPrimary),
    headlineSmall: AppTypography.headlineSmall.copyWith(color: AppColorsDark.textPrimary),
    titleLarge: AppTypography.titleLarge.copyWith(color: AppColorsDark.textPrimary),
    titleMedium: AppTypography.titleMedium.copyWith(color: AppColorsDark.textPrimary),
    titleSmall: AppTypography.titleSmall.copyWith(color: AppColorsDark.textPrimary),
    bodyLarge: AppTypography.bodyLarge.copyWith(color: AppColorsDark.textPrimary),
    bodyMedium: AppTypography.bodyMedium.copyWith(color: AppColorsDark.textPrimary),
    bodySmall: AppTypography.bodySmall.copyWith(color: AppColorsDark.textSecondary),
    labelLarge: AppTypography.labelLarge.copyWith(color: AppColorsDark.textPrimary),
    labelMedium: AppTypography.labelMedium.copyWith(color: AppColorsDark.textSecondary),
    labelSmall: AppTypography.labelSmall.copyWith(color: AppColorsDark.textTertiary),
  ),
  
  // Divider Theme
  dividerTheme: DividerThemeData(
    color: AppColorsDark.divider,
    thickness: 1,
    space: 1,
  ),
  
  // Icon Theme
  iconTheme: IconThemeData(
    color: AppColorsDark.textSecondary,
    size: 24,
  ),
  
  // Floating Action Button Theme
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: AppColorsDark.primaryGreen,
    foregroundColor: AppColorsDark.textPrimary,
    elevation: 4,
    highlightElevation: 6,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.circular),
    ),
  ),
  
  // Bottom Navigation Bar Theme
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: AppColorsDark.backgroundElevated,
    selectedItemColor: AppColorsDark.primaryGreen,
    unselectedItemColor: AppColorsDark.textTertiary,
    selectedLabelStyle: AppTypography.labelSmall.copyWith(
      fontWeight: FontWeight.w600,
      color: AppColorsDark.primaryGreen,
    ),
    unselectedLabelStyle: AppTypography.labelSmall.copyWith(
      color: AppColorsDark.textTertiary,
    ),
    type: BottomNavigationBarType.fixed,
    elevation: 8,
    showSelectedLabels: true,
    showUnselectedLabels: true,
  ),
  
  // Chip Theme
  chipTheme: ChipThemeData(
    backgroundColor: AppColorsDark.backgroundSurface,
    selectedColor: AppColorsDark.primaryGreenTint,
    disabledColor: AppColorsDark.backgroundSurface,
    labelStyle: AppTypography.labelMedium.copyWith(
      color: AppColorsDark.textPrimary,
    ),
    secondaryLabelStyle: AppTypography.labelMedium.copyWith(
      color: AppColorsDark.primaryGreen,
    ),
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.xs,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.circular),
      side: BorderSide.none,
    ),
    side: BorderSide.none,
  ),
  
  // Switch Theme
  switchTheme: SwitchThemeData(
    thumbColor: MaterialStateProperty.resolveWith<Color>(
      (Set<MaterialState> states) {
        if (states.contains(MaterialState.disabled)) {
          return AppColorsDark.textDisabled;
        }
        if (states.contains(MaterialState.selected)) {
          return AppColorsDark.primaryGreen;
        }
        return AppColorsDark.textTertiary;
      },
    ),
    trackColor: MaterialStateProperty.resolveWith<Color>(
      (Set<MaterialState> states) {
        if (states.contains(MaterialState.selected)) {
          return AppColorsDark.primaryGreenTint;
        }
        return AppColorsDark.backgroundSurface;
      },
    ),
  ),
  
  // Checkbox Theme
  checkboxTheme: CheckboxThemeData(
    fillColor: MaterialStateProperty.resolveWith<Color>(
      (Set<MaterialState> states) {
        if (states.contains(MaterialState.selected)) {
          return AppColorsDark.primaryGreen;
        }
        return Colors.transparent;
      },
    ),
    checkColor: MaterialStateProperty.all(AppColorsDark.textPrimary),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.xs),
    ),
  ),
  
  // Progress Indicator Theme
  progressIndicatorTheme: ProgressIndicatorThemeData(
    color: AppColorsDark.primaryGreen,
    linearTrackColor: AppColorsDark.backgroundSurface,
    circularTrackColor: AppColorsDark.backgroundSurface,
  ),
  
  // Dialog Theme
  dialogTheme: DialogThemeData(
    backgroundColor: AppColorsDark.cardDark,
    elevation: 8,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.xl),
    ),
    titleTextStyle: AppTypography.headlineMedium.copyWith(
      color: AppColorsDark.textPrimary,
    ),
    contentTextStyle: AppTypography.bodyMedium.copyWith(
      color: AppColorsDark.textSecondary,
    ),
  ),
  
  // Bottom Sheet Theme
  bottomSheetTheme: BottomSheetThemeData(
    backgroundColor: AppColorsDark.cardDark,
    elevation: 8,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.xl),
      ),
    ),
    modalElevation: 8,
    clipBehavior: Clip.antiAlias,
  ),
  
  // Snackbar Theme
  snackBarTheme: SnackBarThemeData(
    backgroundColor: AppColorsDark.backgroundSurface,
    contentTextStyle: AppTypography.bodyMedium.copyWith(
      color: AppColorsDark.textPrimary,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    ),
    behavior: SnackBarBehavior.floating,
    elevation: 4,
  ),
  
  // List Tile Theme
  listTileTheme: ListTileThemeData(
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.sm,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    ),
    iconColor: AppColorsDark.textSecondary,
  ),
  
  // Page Transitions
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    },
  ),
);

/// Helper function to get colors based on theme
extension AppColorsExtension on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
  
  Color get backgroundColor => isDarkMode
      ? AppColorsDark.backgroundDark
      : AppColors.backgroundLight;
  
  Color get cardColor => isDarkMode
      ? AppColorsDark.cardDark
      : AppColors.cardWhite;
  
  Color get textPrimaryColor => isDarkMode
      ? AppColorsDark.textPrimary
      : AppColors.textPrimary;
  
  Color get textSecondaryColor => isDarkMode
      ? AppColorsDark.textSecondary
      : AppColors.textSecondary;
  
  Color get borderColor => isDarkMode
      ? AppColorsDark.borderDark
      : AppColors.borderLight;
  
  List<BoxShadow> get cardShadow => isDarkMode
      ? AppShadows.cardShadowDark
      : AppShadows.cardShadow;
}
