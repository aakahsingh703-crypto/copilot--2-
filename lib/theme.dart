import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:copilot/utils/post_ride_colors.dart';

// Use PostRideColors throughout the app
class LightModeColors {
  // Core palette - Using PostRideColors
  static const primary = PostRideColors.primaryDarkGreen; // #0A2E27
  static const onPrimary = Color(0xFFFFFFFF);
  static const secondary = PostRideColors.whiteCard; // White
  static const accentTeal = PostRideColors.mintGlowBackground; // #E8F3EF
  // Surfaces
  static const surface = PostRideColors.whiteCard;
  static const scaffoldBg = PostRideColors.pageBackground; // #F7F8FA
  static const cardBg = PostRideColors.whiteCard;
  // Text
  static const textPrimary = PostRideColors.textPrimary; // #0D1A1A
  static const textSecondary = PostRideColors.textSecondary; // #6B6F75
  // States
  static const success = PostRideColors.successGreen;
  static const error = PostRideColors.errorRed;
  static const warning = Color(0xFF9E9E9E);
  // Additional
  static const inactiveIcon = PostRideColors.inactiveIconGrey; // #9CA3AF
  static const cardBorder = PostRideColors.cardBorder; // #E5E7EB
  static const divider = PostRideColors.dividerLine; // #E3E4E8
}

class DarkModeColors {
  static const primary = Color(0xFF66BB6A); // Lighter green for dark mode
  static const onPrimary = Color(0xFF1B5E20);
  static const surface = Color(0xFF101418);
  static const scaffoldBg = Color(0xFF101418);
  static const cardBg = Color(0xFF181C20);
  static const textPrimary = Color(0xFFEDEDED);
  static const textSecondary = Color(0xFFBDBDBD);
  static const accentTeal = Color(0xFF81C784);
  static const success = Color(0xFF4CAF50);
  static const error = Color(0xFFFF6E70);
  static const warning = Color(0xFF9E9E9E);
}

class FontSizes {
  static const double displayLarge = 57.0;
  static const double displayMedium = 45.0;
  static const double displaySmall = 36.0;
  static const double headlineLarge = 32.0;
  static const double headlineMedium = 24.0;
  static const double headlineSmall = 22.0;
  static const double titleLarge = 22.0;
  static const double titleMedium = 18.0;
  static const double titleSmall = 16.0;
  static const double labelLarge = 16.0;
  static const double labelMedium = 14.0;
  static const double labelSmall = 12.0;
  static const double bodyLarge = 16.0;
  static const double bodyMedium = 14.0;
  static const double bodySmall = 12.0;
}

ThemeData get lightTheme => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme(
    brightness: Brightness.light,
    primary: LightModeColors.primary,
    onPrimary: LightModeColors.onPrimary,
    secondary: LightModeColors.accentTeal,
    onSecondary: Colors.white,
    error: LightModeColors.error,
    onError: Colors.white,
    surface: LightModeColors.surface,
    onSurface: LightModeColors.textPrimary,
    primaryContainer: const Color(0xFFC8E6C9),
    onPrimaryContainer: const Color(0xFF1B5E20),
    secondaryContainer: const Color(0xFFE8F5E9),
    onSecondaryContainer: const Color(0xFF2E7D32),
    surfaceContainerHighest: LightModeColors.cardBg,
    surfaceContainerHigh: LightModeColors.cardBg,
    surfaceContainer: LightModeColors.cardBg,
    surfaceContainerLow: LightModeColors.scaffoldBg,
    surfaceContainerLowest: LightModeColors.scaffoldBg,
    inversePrimary: const Color(0xFF81C784),
    shadow: Colors.black,
    surfaceTint: LightModeColors.primary,
    outline: const Color(0xFFE0E0E0),
    outlineVariant: const Color(0xFFE0E0E0),
    scrim: Colors.black,
    tertiary: const Color(0xFF6750A4),
    onTertiary: Colors.white,
    tertiaryContainer: const Color(0xFFEADDFF),
    onTertiaryContainer: const Color(0xFF21005E),
  ),
  scaffoldBackgroundColor: PostRideColors.pageBackground,
  appBarTheme: AppBarTheme(
    backgroundColor: PostRideColors.whiteCard,
    foregroundColor: PostRideColors.textPrimary,
    elevation: 0,
    centerTitle: false,
    titleTextStyle: const TextStyle(
      color: PostRideColors.textPrimary,
      fontSize: 18,
      fontWeight: FontWeight.w700,
    ),
    iconTheme: const IconThemeData(color: PostRideColors.textPrimary, size: 24),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: PostRideColors.primaryDarkGreen,
      foregroundColor: Colors.white,
      elevation: 6, // 3D elevation for buttons
      shadowColor: PostRideColors.primaryDarkGreen.withOpacity(0.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      side: const BorderSide(color: PostRideColors.cardBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: PostRideColors.mintGlowBackground, // #E8F3EF
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: PostRideColors.cardBorder, width: 1),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: PostRideColors.cardBorder, width: 1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: PostRideColors.primaryDarkGreen, width: 2),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    hintStyle: const TextStyle(
      color: Color(0xFF2A2A2A), // Slight black for better visibility
      fontWeight: FontWeight.w400,
    ),
    labelStyle: const TextStyle(
      color: PostRideColors.textSecondary,
      fontWeight: FontWeight.w500,
    ),
  ),
  textTheme:
      TextTheme(
        displayLarge: GoogleFonts.inter(
          fontSize: FontSizes.displayLarge,
          fontWeight: FontWeight.normal,
        ),
        displayMedium: GoogleFonts.inter(
          fontSize: FontSizes.displayMedium,
          fontWeight: FontWeight.normal,
        ),
        displaySmall: GoogleFonts.inter(
          fontSize: FontSizes.displaySmall,
          fontWeight: FontWeight.w600,
        ),
        headlineLarge: GoogleFonts.inter(
          fontSize: FontSizes.headlineLarge,
          fontWeight: FontWeight.normal,
        ),
        headlineMedium: GoogleFonts.inter(
          fontSize: FontSizes.headlineMedium,
          fontWeight: FontWeight.w500,
        ),
        headlineSmall: GoogleFonts.inter(
          fontSize: FontSizes.headlineSmall,
          fontWeight: FontWeight.bold,
        ),
        titleLarge: GoogleFonts.inter(
          fontSize: FontSizes.titleLarge,
          fontWeight: FontWeight.w500,
        ),
        titleMedium: GoogleFonts.inter(
          fontSize: FontSizes.titleMedium,
          fontWeight: FontWeight.w500,
        ),
        titleSmall: GoogleFonts.inter(
          fontSize: FontSizes.titleSmall,
          fontWeight: FontWeight.w500,
        ),
        labelLarge: GoogleFonts.inter(
          fontSize: FontSizes.labelLarge,
          fontWeight: FontWeight.w500,
        ),
        labelMedium: GoogleFonts.inter(
          fontSize: FontSizes.labelMedium,
          fontWeight: FontWeight.w500,
        ),
        labelSmall: GoogleFonts.inter(
          fontSize: FontSizes.labelSmall,
          fontWeight: FontWeight.w500,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: FontSizes.bodyLarge,
          fontWeight: FontWeight.normal,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: FontSizes.bodyMedium,
          fontWeight: FontWeight.normal,
        ),
        bodySmall: GoogleFonts.inter(
          fontSize: FontSizes.bodySmall,
          fontWeight: FontWeight.normal,
        ),
      ).apply(
        bodyColor: LightModeColors.textPrimary,
        displayColor: LightModeColors.textPrimary,
      ),
);

ThemeData get darkTheme => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme(
    brightness: Brightness.dark,
    primary: DarkModeColors.primary,
    onPrimary: DarkModeColors.onPrimary,
    secondary: DarkModeColors.accentTeal,
    onSecondary: Colors.black,
    error: DarkModeColors.error,
    onError: Colors.black,
    surface: DarkModeColors.surface,
    onSurface: DarkModeColors.textPrimary,
    primaryContainer: const Color(0xFF2E7D32),
    onPrimaryContainer: const Color(0xFFC8E6C9),
    secondaryContainer: const Color(0xFF1B5E20),
    onSecondaryContainer: const Color(0xFFE8F5E9),
    surfaceContainerHighest: DarkModeColors.cardBg,
    surfaceContainerHigh: DarkModeColors.cardBg,
    surfaceContainer: DarkModeColors.cardBg,
    surfaceContainerLow: DarkModeColors.scaffoldBg,
    surfaceContainerLowest: DarkModeColors.scaffoldBg,
    inversePrimary: const Color(0xFF4CAF50),
    shadow: Colors.black,
    surfaceTint: DarkModeColors.primary,
    outline: const Color(0xFF2C2C2C),
    outlineVariant: const Color(0xFF2C2C2C),
    scrim: Colors.black,
    tertiary: const Color(0xFFCFBCFF),
    onTertiary: Colors.black,
    tertiaryContainer: const Color(0xFF35296F),
    onTertiaryContainer: Colors.white,
  ),
  scaffoldBackgroundColor: DarkModeColors.scaffoldBg,
  appBarTheme: AppBarTheme(
    backgroundColor: DarkModeColors.surface,
    foregroundColor: DarkModeColors.textPrimary,
    elevation: 0,
  ),
  cardTheme: CardThemeData(
    color: DarkModeColors.cardBg,
    margin: EdgeInsets.zero,
    elevation: 4, // 3D elevation
    shadowColor: Colors.black.withOpacity(0.3),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: DarkModeColors.primary,
      foregroundColor: Colors.black,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      side: BorderSide(color: DarkModeColors.primary.withValues(alpha: 0.3)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFF1C2126),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    hintStyle: const TextStyle(
      color: DarkModeColors.textSecondary,
      fontWeight: FontWeight.w400,
    ),
    labelStyle: const TextStyle(
      color: DarkModeColors.textSecondary,
      fontWeight: FontWeight.w500,
    ),
  ),
  textTheme:
      TextTheme(
        displayLarge: GoogleFonts.inter(
          fontSize: FontSizes.displayLarge,
          fontWeight: FontWeight.normal,
        ),
        displayMedium: GoogleFonts.inter(
          fontSize: FontSizes.displayMedium,
          fontWeight: FontWeight.normal,
        ),
        displaySmall: GoogleFonts.inter(
          fontSize: FontSizes.displaySmall,
          fontWeight: FontWeight.w600,
        ),
        headlineLarge: GoogleFonts.inter(
          fontSize: FontSizes.headlineLarge,
          fontWeight: FontWeight.normal,
        ),
        headlineMedium: GoogleFonts.inter(
          fontSize: FontSizes.headlineMedium,
          fontWeight: FontWeight.w500,
        ),
        headlineSmall: GoogleFonts.inter(
          fontSize: FontSizes.headlineSmall,
          fontWeight: FontWeight.bold,
        ),
        titleLarge: GoogleFonts.inter(
          fontSize: FontSizes.titleLarge,
          fontWeight: FontWeight.w500,
        ),
        titleMedium: GoogleFonts.inter(
          fontSize: FontSizes.titleMedium,
          fontWeight: FontWeight.w500,
        ),
        titleSmall: GoogleFonts.inter(
          fontSize: FontSizes.titleSmall,
          fontWeight: FontWeight.w500,
        ),
        labelLarge: GoogleFonts.inter(
          fontSize: FontSizes.labelLarge,
          fontWeight: FontWeight.w500,
        ),
        labelMedium: GoogleFonts.inter(
          fontSize: FontSizes.labelMedium,
          fontWeight: FontWeight.w500,
        ),
        labelSmall: GoogleFonts.inter(
          fontSize: FontSizes.labelSmall,
          fontWeight: FontWeight.w500,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: FontSizes.bodyLarge,
          fontWeight: FontWeight.normal,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: FontSizes.bodyMedium,
          fontWeight: FontWeight.normal,
        ),
        bodySmall: GoogleFonts.inter(
          fontSize: FontSizes.bodySmall,
          fontWeight: FontWeight.normal,
        ),
      ).apply(
        bodyColor: DarkModeColors.textPrimary,
        displayColor: DarkModeColors.textPrimary,
      ),
);
