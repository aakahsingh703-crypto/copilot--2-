import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:copilot/firebase_options.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/providers/auth_provider.dart'; // This now has backendAvailableProvider
import 'package:copilot/screens/auth/login_screen.dart';
import 'package:copilot/screens/main_navigation_screen.dart';
import 'package:copilot/screens/splash/splash_screen.dart';
import 'package:copilot/screens/no_backend_screen.dart';
import 'package:copilot/screens/onboarding/welcome_screen.dart';
import 'package:copilot/screens/safety/public_safety_link_screen.dart';
import 'package:copilot/screens/profile/profile_completion_screen.dart';
import 'package:copilot/providers/settings_provider.dart';
import 'package:copilot/providers/language_provider.dart';
import 'package:copilot/l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  bool firebaseOk = false;
  try {
    // Initialize Firebase for all platforms (web, android, iOS)
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseOk = true;
    // Simple log to Dreamflow console for diagnostics
    // ignore: avoid_print
    print('[Startup] Firebase initialized successfully');
  } catch (e) {
    // Firebase not configured. We'll run the app without backend and show guidance UI.
    firebaseOk = false;
    // ignore: avoid_print
    print('[Startup] Firebase initialization failed: $e');
  }
  runApp(
    ProviderScope(
      overrides: [backendAvailableProvider.overrideWithValue(firebaseOk)],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final locale = ref.watch(languageProvider);

    return MaterialApp(
      title: 'CoRoute',
      debugShowCheckedModeBanner: false,
      theme: appLightTheme, // Use new modernized design system theme
      darkTheme: appDarkTheme, // Use new modernized dark theme
      themeMode: settings.themeMode,
      locale: locale,
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'), // English
        Locale('hi'), // Hindi
        Locale('fr'), // French
        Locale('de'), // German
        Locale('es'), // Spanish
      ],
      home: const AuthWrapper(),
      routes: {
        '/safety/:token': (context) {
          final token =
              ModalRoute.of(context)!.settings.arguments as String? ??
              Uri.base.queryParameters['token'] ??
              '';
          return PublicSafetyLinkScreen(shareToken: token);
        },
      },
      onGenerateRoute: (settings) {
        // Handle deep links like /safety/{token}
        if (settings.name?.startsWith('/safety/') == true) {
          final token = settings.name!.split('/').last;
          return MaterialPageRoute(
            builder: (_) => PublicSafetyLinkScreen(shareToken: token),
            settings: settings,
          );
        }
        return null;
      },
      builder: (context, child) {
        // Remove any privacy/terms watermark overlay
        return child ?? const SizedBox.shrink();
      },
    );
  }
}

class AuthWrapper extends ConsumerWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final backendAvailable = ref.watch(backendAvailableProvider);
    if (!backendAvailable) {
      return const NoBackendScreen();
    }

    // Watch authentication state
    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (user) {
        if (user == null) {
          // Show welcome screen for unauthenticated users
          return const _SplashGate(child: WelcomeScreen());
        }
        // Check if user is anonymous (guest)
        final isGuest = user.isAnonymous;

        // Check if profile is complete
        final userDataAsync = ref.watch(currentUserDataProvider);
        return userDataAsync.when(
          data: (userData) {
            // For guest users, allow access but with restrictions
            if (isGuest) {
              return const _SplashGate(child: MainNavigationScreen());
            }

            // For authenticated users, check if profile is complete
            // Profile is complete if: name, email, gender, and dateOfBirth are filled
            if (userData == null ||
                userData.name.trim().isEmpty ||
                userData.email.trim().isEmpty ||
                userData.gender.isEmpty ||
                userData.dateOfBirth == null) {
              // Show profile completion screen
              return const _SplashGate(child: ProfileCompletionWrapper());
            }
            // Show main navigation for authenticated users with complete profile
            return const _SplashGate(child: MainNavigationScreen());
          },
          loading: () => const SplashScreen(),
          error: (_, __) {
            // For guest users, allow access even if Firestore data fails
            if (isGuest) {
              return const _SplashGate(child: MainNavigationScreen());
            }
            return const _SplashGate(child: MainNavigationScreen());
          },
        );
      },
      loading: () => const SplashScreen(),
      error: (err, stack) {
        // On error, show welcome screen so user can login
        return const _SplashGate(child: WelcomeScreen());
      },
    );
  }
}

class ProfileCompletionWrapper extends ConsumerWidget {
  const ProfileCompletionWrapper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const ProfileCompletionScreen();
  }
}

class _SplashGate extends StatefulWidget {
  const _SplashGate({required this.child});
  final Widget child;

  @override
  State<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<_SplashGate> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    // Ensure splash is visible for a minimum duration to show the animation.
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return _ready ? widget.child : const SplashScreen();
  }
}
