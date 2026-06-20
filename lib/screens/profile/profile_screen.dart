import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/providers/auth_provider.dart';
import 'package:copilot/screens/profile/edit_profile_screen.dart';
import 'package:copilot/screens/auth/login_screen.dart';
import 'package:copilot/screens/auth/signup_screen.dart';
import 'package:copilot/screens/profile/verify_identity_screen.dart';
import 'package:copilot/providers/settings_provider.dart';
import 'package:copilot/providers/vehicle_provider.dart';
import 'package:copilot/screens/profile/vehicles_screen.dart';
import 'package:copilot/screens/profile/about_screen.dart';
import 'package:copilot/screens/safety/safety_center_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'dart:typed_data';
import 'notifications_page.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/providers/booking_provider.dart';
import 'package:copilot/models/booking_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/models/vehicle_model.dart';
import 'package:copilot/providers/language_provider.dart';
import 'package:copilot/l10n/app_localizations.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final userDataAsync = ref.watch(currentUserDataProvider);
    final authState = ref.watch(authStateProvider);
    final settings = ref.watch(settingsProvider);
    final driverMode = settings.driverMode;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: Column(
        children: [
          // Dark Green Header
          _buildHeader(context, ref, userDataAsync),
          // Main Content
          Expanded(
            child: authState.when(
              data: (authUser) {
                if (authUser == null) {
                  return _buildLoginPrompt(context);
                }
                return userDataAsync.when(
                  data: (userData) {
                    if (userData == null) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return _buildContent(context, ref, userData);
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (err, stack) => Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Error loading user data: $err'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            ref.invalidate(currentUserDataProvider);
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Error: $err'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        ref.invalidate(authStateProvider);
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    WidgetRef ref,
    AsyncValue userDataAsync,
  ) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        MediaQuery.of(context).padding.top + AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryGreenDark,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(AppRadius.xl),
          bottomRight: Radius.circular(AppRadius.xl),
        ),
      ),
      child: userDataAsync.when(
        data: (userData) {
          if (userData == null) {
            return const SizedBox.shrink();
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile Picture on the left
              CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.cardWhite.withOpacity(0.2),
                backgroundImage: userData.photoUrl.isNotEmpty
                    ? NetworkImage(userData.photoUrl)
                    : null,
                child: userData.photoUrl.isEmpty
                    ? Icon(Icons.person, size: 40, color: AppColors.cardWhite)
                    : null,
              ),
              const SizedBox(width: AppSpacing.md),
              // User info on the right
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name
                    Text(
                      userData.name,
                      style: AppTypography.titleLarge.copyWith(
                        color: AppColors.cardWhite,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    // Email
                    Text(
                      userData.email,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.cardWhite.withOpacity(0.9),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    // Rating Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.cardWhite.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star, color: AppColors.warning, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            userData.rating.toStringAsFixed(1),
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.cardWhite,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => Center(
          child: CircularProgressIndicator(color: AppColors.cardWhite),
        ),
        error: (_, __) => const SizedBox.shrink(),
      ),
    );
  }

  Widget _buildLoginPrompt(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_outline, size: 72, color: AppColors.primaryGreen),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Please log in',
              style: AppTypography.titleLarge.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Sign in to manage your profile and see your rides.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryGreenDark,
                    ),
                    child: const Text('Login'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SignUpScreen()),
                      );
                    },
                    child: const Text('Sign Up'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, userData) {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Gap between header and summary card
          const SizedBox(height: AppSpacing.xl),
          // Summary Card
          _buildSummaryCard(context, ref, userData),
          const SizedBox(height: AppSpacing.lg),
          // Account Section
          _buildSection(
            context,
            title: 'Account',
            children: [
              _buildMenuItem(
                context,
                icon: Icons.person_outline,
                title: 'Edit Profile',
                subtitle: userData.name,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const EditProfileScreen(),
                    ),
                  );
                },
              ),
              _buildMenuItem(
                context,
                icon: Icons.shield_outlined,
                title: 'Verification',
                subtitle: userData.isIdVerified ? 'Verified' : 'Not Verified',
                trailing: userData.isIdVerified
                    ? Icon(
                        Icons.check_circle,
                        color: AppColors.success,
                        size: 20,
                      )
                    : null,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const VerifyIdentityScreen(),
                    ),
                  );
                },
              ),
              _buildMenuItem(
                context,
                icon: Icons.directions_car_outlined,
                title: 'My Vehicles',
                subtitle: ref
                    .watch(userVehiclesFutureProvider)
                    .when(
                      data: (vehicles) =>
                          '${vehicles.length} ${vehicles.length == 1 ? 'vehicle' : 'vehicles'}',
                      loading: () => 'Loading...',
                      error: (_, __) => '0 vehicles',
                    ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const VehiclesScreen()),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          // Preferences Section
          _buildSection(
            context,
            title: AppLocalizations.of(context)?.settings ?? 'Preferences',
            children: [
              _buildMenuItem(
                context,
                icon: Icons.notifications_outlined,
                title:
                    AppLocalizations.of(context)?.notifications ??
                    'Notifications',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NotificationsPage(),
                    ),
                  );
                },
              ),
              _buildLanguageMenuItem(context, ref),
              _buildMenuItem(
                context,
                icon: Icons.lock_outline,
                title: 'Privacy & Security',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SafetyCenterScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          // Support Section
          _buildSection(
            context,
            title: 'Support',
            children: [
              _buildMenuItem(
                context,
                icon: Icons.info_outline,
                title: 'About',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AboutScreen()),
                  );
                },
              ),
              _buildMenuItem(
                context,
                icon: Icons.help_outline,
                title: 'Help & Support',
                onTap: () {
                  // TODO: Navigate to help screen
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Help & Support coming soon')),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          // Wallet Section
          _buildWalletSection(context, ref, userData),
          const SizedBox(height: AppSpacing.lg),
          // Driver Mode Toggle (before Logout)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: BorderRadius.circular(AppRadius.md),
                boxShadow: AppShadows.cardShadow,
              ),
              child: Row(
                children: [
                  Icon(Icons.directions_car, color: AppColors.primaryGreenDark),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Driver Mode',
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Switch(
                    value: ref.watch(settingsProvider).driverMode,
                    onChanged: (value) {
                      ref.read(settingsProvider.notifier).setDriverMode(value);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            value
                                ? 'Driver Mode Enabled'
                                : 'Driver Mode Disabled',
                          ),
                        ),
                      );
                    },
                    activeColor: AppColors.primaryGreenDark,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          // Log Out Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: BorderRadius.circular(AppRadius.md),
                boxShadow: AppShadows.cardShadow,
              ),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(
                    Icons.arrow_forward,
                    color: AppColors.cardWhite,
                    size: 20,
                  ),
                ),
                title: Text(
                  'Log Out',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () async {
                  await ref.read(authServiceProvider).signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          // App Info
          Text(
            'PoolRide v1.0.0',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: () {},
                child: Text(
                  'Terms',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.primaryGreenDark,
                  ),
                ),
              ),
              Text(' ', style: AppTypography.bodySmall),
              TextButton(
                onPressed: () {},
                child: Text(
                  'Privacy',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.primaryGreenDark,
                  ),
                ),
              ),
              Text(' ', style: AppTypography.bodySmall),
              TextButton(
                onPressed: () {},
                child: Text(
                  'Help',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.primaryGreenDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, WidgetRef ref, userData) {
    // Get trips count from bookings
    final bookingsAsync = ref.watch(passengerBookingsProvider(userData.id));

    final memberYear = userData.createdAt.year;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.cardShadow,
      ),
      child: bookingsAsync.when(
        data: (bookings) {
          final tripsCount = bookings.length;
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem('$tripsCount Trips', Icons.directions_car),
              _buildStatItem(
                '${userData.rating.toStringAsFixed(1)}★ Rating',
                Icons.star,
              ),
              _buildStatItem('$memberYear Member', Icons.calendar_today),
            ],
          );
        },
        loading: () => Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem('0 Trips', Icons.directions_car),
            _buildStatItem(
              '${userData.rating.toStringAsFixed(1)}★ Rating',
              Icons.star,
            ),
            _buildStatItem('$memberYear Member', Icons.calendar_today),
          ],
        ),
        error: (_, __) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem('0 Trips', Icons.directions_car),
            _buildStatItem(
              '${userData.rating.toStringAsFixed(1)}★ Rating',
              Icons.star,
            ),
            _buildStatItem('$memberYear Member', Icons.calendar_today),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primaryGreenDark, size: 24),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Text(
            title,
            style: AppTypography.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...children,
      ],
    );
  }

  Widget _buildLanguageMenuItem(BuildContext context, WidgetRef ref) {
    final currentLanguage = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);
    final currentLang = languageNotifier.getCurrentLanguage();

    return _buildMenuItem(
      context,
      icon: Icons.language,
      title: AppLocalizations.of(context)?.language ?? 'Language',
      subtitle: currentLang?.name ?? 'English',
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: () {
        _showLanguageSelector(context, ref);
      },
    );
  }

  void _showLanguageSelector(BuildContext context, WidgetRef ref) {
    final currentLanguage = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.of(context)?.selectLanguage ?? 'Select Language',
              style: AppTypography.titleLarge.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ...supportedLanguages.map((lang) {
              final isSelected = lang.code == currentLanguage.languageCode;
              return ListTile(
                leading: Icon(
                  isSelected ? Icons.check_circle : Icons.circle_outlined,
                  color: isSelected
                      ? AppColors.primaryGreenDark
                      : AppColors.textSecondary,
                ),
                title: Text(
                  lang.name,
                  style: AppTypography.bodyLarge.copyWith(
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.normal,
                    color: isSelected
                        ? AppColors.primaryGreenDark
                        : AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  _getLanguageNativeName(lang.code),
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                onTap: () {
                  languageNotifier.setLanguage(lang.locale);
                  Navigator.of(context).pop();
                },
              );
            }),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }

  String _getLanguageNativeName(String code) {
    switch (code) {
      case 'en':
        return 'English';
      case 'hi':
        return 'हिंदी';
      case 'fr':
        return 'Français';
      case 'de':
        return 'Deutsch';
      case 'es':
        return 'Español';
      default:
        return 'English';
    }
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: AppShadows.cardShadow,
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primaryGreenDark),
        title: Text(
          title,
          style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              )
            : null,
        trailing: trailing ?? const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Widget _buildWalletSection(BuildContext context, WidgetRef ref, userData) {
    // TODO: Get actual wallet data from provider/service
    const availableBalance = 127.50;
    const earned = 1247.0;
    const spent = 892.0;

    return _buildSection(
      context,
      title: 'Wallet',
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.cardWhite,
            borderRadius: BorderRadius.circular(AppRadius.md),
            boxShadow: AppShadows.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Available Balance',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '₹${availableBalance.toStringAsFixed(2)}',
                style: AppTypography.headlineMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundPastel,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '₹${earned.toStringAsFixed(0)}',
                            style: AppTypography.titleLarge.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryGreenDark,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Earned',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.accentBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '₹${spent.toStringAsFixed(0)}',
                            style: AppTypography.titleLarge.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.accentBlue,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Spent',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> _onChangePhoto(BuildContext context, WidgetRef ref) async {
  final theme = Theme.of(context);
  final picker = ImagePicker();

  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    backgroundColor: theme.colorScheme.surface,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Take Photo'),
            onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from Gallery'),
            onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );

  if (source == null) return;

  try {
    final xFile = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 88,
      requestFullMetadata: false,
    );
    if (xFile == null) return;

    final bytes = await xFile.readAsBytes();

    final path = xFile.path.toLowerCase();
    final isPng = path.endsWith('.png');
    final ext = isPng ? 'png' : 'jpg';
    // Crop the image (square avatar)
    final cropped = await ImageCropper().cropImage(
      sourcePath: xFile.path,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      compressFormat: isPng ? ImageCompressFormat.png : ImageCompressFormat.jpg,
      compressQuality: 90,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Profile Photo',
          toolbarColor: AppColors.primaryGreenDark,
          toolbarWidgetColor: AppColors.cardWhite,
          hideBottomControls: true,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
        ),
        IOSUiSettings(
          title: 'Crop Profile Photo',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
        ),
        WebUiSettings(context: context),
      ],
    );
    if (cropped == null) return;

    // Show uploading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    // Try to infer extension from original path
    final auth = ref.read(authServiceProvider);
    final croppedBytes = await cropped.readAsBytes();
    final url = await auth.uploadProfilePhotoBytes(
      croppedBytes,
      'profile_photo.$ext',
    );

    if (context.mounted) {
      Navigator.of(context).pop(); // close loading
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile photo updated')));
      // Refresh user data
      ref.invalidate(currentUserDataProvider);
    }
  } catch (e) {
    if (context.mounted) {
      Navigator.of(context).maybePop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to update photo: $e')));
    }
  }
}
