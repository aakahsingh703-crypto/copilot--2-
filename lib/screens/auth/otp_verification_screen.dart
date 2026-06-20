import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/providers/auth_provider.dart';
import 'package:copilot/screens/main_navigation_screen.dart';
import 'package:copilot/models/user_model.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/widgets/animations/animated_scale_button.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

class OTPVerificationScreen extends ConsumerStatefulWidget {
  final String phoneNumber;
  final bool isSignUp;
  final Map<String, dynamic>? userData;

  const OTPVerificationScreen({
    super.key,
    required this.phoneNumber,
    required this.isSignUp,
    this.userData,
  });

  @override
  ConsumerState<OTPVerificationScreen> createState() =>
      _OTPVerificationScreenState();
}

class _OTPVerificationScreenState extends ConsumerState<OTPVerificationScreen> {
  final List<TextEditingController> _otpControllers = List.generate(
    6,
    (index) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (index) => FocusNode());
  bool _isLoading = false;
  String _verificationId = '';
  int? _resendToken;
  bool _otpSent = false;

  @override
  void initState() {
    super.initState();
    _setupFocusNodes();
    _sendOtp();
  }

  void _setupFocusNodes() {
    // Setup listeners for smooth navigation between OTP fields
    for (int i = 0; i < _focusNodes.length; i++) {
      _otpControllers[i].addListener(() {
        final text = _otpControllers[i].text;
        if (text.length == 1 && i < _focusNodes.length - 1) {
          // Move to next field when a digit is entered
          Future.microtask(() {
            _focusNodes[i + 1].requestFocus();
          });
        }
      });
    }
  }

  void _sendOtp() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final authService = ref.read(authServiceProvider);

      await authService.verifyPhoneNumber(
        phoneNumber: widget.phoneNumber,
        onCodeSent: (String verificationId, int? resendToken) {
          setState(() {
            _verificationId = verificationId;
            _resendToken = resendToken;
            _isLoading = false;
            _otpSent = true;
          });
          // ignore: avoid_print
          print(
            '[OTP] Code sent to ${widget.phoneNumber} (verificationId set)',
          );
          // ignore: avoid_print
          print('[OTP] Verification ID: $verificationId');

          // Show helpful message for test phone numbers
          final isTestNumber =
              widget.phoneNumber.contains('+1') ||
              widget.phoneNumber.contains('+91') &&
                  widget.phoneNumber.length <= 13;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('OTP sent to ${_getMaskedPhoneNumber()}'),
              duration: const Duration(seconds: 4),
              action: isTestNumber
                  ? SnackBarAction(
                      label: 'Test Mode?',
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'For testing: Add your phone number in Firebase Console > Authentication > Sign-in method > Phone > Phone numbers for testing. The test OTP code will be shown in the console logs.',
                            ),
                            duration: Duration(seconds: 6),
                          ),
                        );
                      },
                    )
                  : null,
            ),
          );
        },
        onVerificationFailed: (FirebaseAuthException e) {
          setState(() {
            _isLoading = false;
          });
          final msg = _friendlyOtpError(e);
          // ignore: avoid_print
          print(
            '[OTP] onVerificationFailed code=${e.code} message=${e.message}',
          );
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Failed to send OTP: $msg')));
        },
        onVerificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-verification on Android devices
          await _signInWithCredential(credential);
        },
        onCodeAutoRetrievalTimeout: (String verificationId) {
          setState(() {
            _verificationId = verificationId;
          });
        },
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      // ignore: avoid_print
      print('[OTP] verifyPhoneNumber threw: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  String _friendlyOtpError(FirebaseAuthException e) {
    final code = e.code;
    final message = (e.message ?? '').toLowerCase();
    final host = Uri.base.host.isEmpty ? 'this domain' : Uri.base.host;

    // Common phone auth errors with actionable guidance
    if (code == 'invalid-phone-number') {
      return 'Invalid phone number format. Please use E.164 format with country code (e.g., +911234567890). Make sure the phone number includes the country code.';
    }
    if (code == 'too-many-requests') {
      return 'Too many OTP requests. Please wait a few minutes before trying again.';
    }
    if (code == 'network-request-failed') {
      return 'Network error. Please check your internet connection and try again.';
    }
    if (code == 'quota-exceeded') {
      return 'SMS quota exceeded. For testing: Add your phone number in Firebase Console > Authentication > Sign-in method > Phone > Phone numbers for testing. The test OTP code will be shown in the console logs.';
    }
    if (code == 'missing-phone-number' || code == 'invalid-verification-code') {
      return 'Invalid verification. Please check your phone number format and try again.';
    }
    if (code == 'session-expired') {
      return 'OTP session expired. Please request a new OTP.';
    }
    if (code == 'app-not-authorized') {
      return 'App not authorized. Please check Firebase configuration:\n1. Ensure SHA-1 fingerprint is added (Android)\n2. Ensure APNs certificate is configured (iOS)\n3. Check Firebase project settings.';
    }
    if (code == 'captcha-check-failed' || code == 'missing-or-invalid-nonce') {
      return 'reCAPTCHA verification failed. Please try again.';
    }

    // Web-specific: reCAPTCHA / authorized domain issues
    if (kIsWeb &&
        (message.contains('hostname match not found') ||
            code == 'web-internal-error' ||
            code == 'captcha-check-failed')) {
      return 'Web domain not authorized. Please:\n1. Add "$host" to Firebase Console > Authentication > Settings > Authorized domains\n2. Ensure reCAPTCHA is enabled for your domain\n3. Try again after a few moments.';
    }

    // Provide helpful message for missing OTP (common in development)
    if (message.contains('sms') ||
        message.contains('otp') ||
        code == 'missing-verification-code') {
      return 'OTP not received. Troubleshooting:\n1. Check if phone number is in test numbers list (Firebase Console)\n2. Verify phone number format: +[country code][number]\n3. Check console logs for test OTP code\n4. Ensure Phone authentication is enabled in Firebase Console.';
    }

    return e.message ??
        'Error: ${e.code}. Please check:\n1. Phone number format (+[country code][number])\n2. Firebase Phone Auth is enabled\n3. For testing: Add phone to test numbers in Firebase Console\n4. Check console logs for detailed error.';
  }

  Future<void> _signInWithCredential(PhoneAuthCredential credential) async {
    try {
      final authService = ref.read(authServiceProvider);
      final UserCredential userCredential = await authService
          .signInWithPhoneCredential(credential);

      if (widget.isSignUp && widget.userData != null) {
        // Create user in Firestore for sign-up
        final now = DateTime.now();
        // Parse dateOfBirth from userData
        DateTime? dateOfBirth;
        final dobData = widget.userData!['dateOfBirth'];
        if (dobData != null) {
          if (dobData is DateTime) {
            dateOfBirth = dobData;
          } else if (dobData is Timestamp) {
            dateOfBirth = dobData.toDate();
          }
        }

        final userModel = UserModel(
          id: userCredential.user!.uid,
          email: widget.userData!['email'] as String? ?? '',
          phone: widget.userData!['phone'] as String? ?? widget.phoneNumber,
          name: widget.userData!['name'] as String? ?? '',
          photoUrl: '',
          dateOfBirth: dateOfBirth,
          createdAt: now,
          updatedAt: now,
          rating: 0.0,
          totalRides: 0,
        );

        // Store user data with password hash if password was provided
        final userDataToStore = userModel.toJson();
        final password = widget.userData!['password'] as String?;
        if (password != null && password.isNotEmpty) {
          // Hash password using the same method as AuthService
          final passwordHash = _hashPassword(password);
          userDataToStore['passwordHash'] = passwordHash;

          // Also create email/password account in Firebase Auth for future password login
          try {
            final email =
                widget.userData!['email'] as String? ??
                _generateEmailFromPhone(widget.phoneNumber);
            // Create email/password account with the same UID by linking accounts
            // First, create the email/password credential
            final emailCredential = EmailAuthProvider.credential(
              email: email,
              password: password,
            );
            // Link the credential to the current user
            await userCredential.user!.linkWithCredential(emailCredential);
          } catch (e) {
            // If linking fails (e.g., email already exists), try creating the account separately
            // This handles the case where we need to create email/password auth
            try {
              final email =
                  widget.userData!['email'] as String? ??
                  _generateEmailFromPhone(widget.phoneNumber);
              await FirebaseAuth.instance.createUserWithEmailAndPassword(
                email: email,
                password: password,
              );
            } catch (e2) {
              // If email/password account already exists or can't be created, that's okay
              // The OTP auth is already successful and password hash is stored
            }
          }
        }

        await FirebaseFirestore.instance
            .collection('users')
            .doc(userCredential.user!.uid)
            .set(userDataToStore);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account created successfully!')),
        );
      } else {
        // For login: Ensure user document exists in Firestore
        // Check if user document exists, if not create it
        final existingUser = await authService.getCurrentUserDataOnce();
        if (existingUser == null) {
          // User document doesn't exist, create it with basic info
          final now = DateTime.now();
          final userModel = UserModel(
            id: userCredential.user!.uid,
            email: userCredential.user!.email ?? '',
            phone: widget.phoneNumber,
            name: userCredential.user!.displayName ?? '',
            photoUrl: userCredential.user!.photoURL ?? '',
            createdAt: now,
            updatedAt: now,
            rating: 0.0,
            totalRides: 0,
          );

          await authService.createUserInFirestore(
            userCredential.user!,
            userModel,
          );
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Logged in successfully!')),
        );
      }

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Authentication failed: $e')));
      }
    }
  }

  void _verifyOTP() async {
    final otp = _otpControllers.map((controller) => controller.text).join();

    if (otp.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter complete OTP')),
      );
      return;
    }

    if (_verificationId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OTP not sent yet. Please try again.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Create PhoneAuthCredential with the OTP
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId,
        smsCode: otp,
      );

      await _signInWithCredential(credential);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('OTP verification failed: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _resendOTP() {
    _sendOtp();
  }

  String _getMaskedPhoneNumber() {
    final phone = widget.phoneNumber;
    if (phone.length <= 5) return phone;
    return '***${phone.substring(phone.length - 5)}';
  }

  void _handlePaste(String pastedText) {
    // Remove non-digits and take first 6 digits
    final cleanedText = pastedText.replaceAll(RegExp(r'[^\d]'), '');
    final digits = cleanedText.length > 6
        ? cleanedText.substring(0, 6)
        : cleanedText;

    if (digits.length == 6) {
      // Fill all fields with pasted digits
      for (int i = 0; i < 6; i++) {
        _otpControllers[i].text = digits[i];
      }
      // Focus on last field
      _focusNodes[5].requestFocus();
      // Auto-submit
      Future.delayed(const Duration(milliseconds: 100), () {
        _verifyOTP();
      });
    } else if (digits.isNotEmpty) {
      // Fill available fields
      for (int i = 0; i < digits.length && i < 6; i++) {
        _otpControllers[i].text = digits[i];
      }
      // Focus on next empty field
      final nextIndex = digits.length < 6 ? digits.length : 5;
      _focusNodes[nextIndex].requestFocus();
    }
  }

  Widget _buildOTPInput(int index) {
    final theme = Theme.of(context);

    return SizedBox(
      width: 50,
      height: 56,
      child: TextField(
        controller: _otpControllers[index],
        focusNode: _focusNodes[index],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        style: AppTypography.headlineSmall.copyWith(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(1),
        ],
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: theme.colorScheme.surfaceVariant,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: BorderSide(color: theme.colorScheme.outline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
          ),
        ),
        onChanged: (value) {
          // Handle paste - if value length > 1, it might be a paste
          if (value.length > 1) {
            _handlePaste(value);
            return;
          }

          // Handle backspace - move to previous field if current is empty
          if (value.isEmpty && index > 0) {
            Future.microtask(() {
              _focusNodes[index - 1].requestFocus();
            });
          }

          // Auto-submit when all fields are filled
          if (value.length == 1 && index == 5) {
            final allFilled = _otpControllers.every(
              (controller) => controller.text.isNotEmpty,
            );
            if (allFilled) {
              // Small delay to ensure last digit is visible
              Future.delayed(const Duration(milliseconds: 100), () {
                _verifyOTP();
              });
            }
          }
        },
        onTap: () {
          // Select all text when tapping on a field
          _otpControllers[index].selection = TextSelection(
            baseOffset: 0,
            extentOffset: _otpControllers[index].text.length,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [
                    AppColorsDark.backgroundDark,
                    AppColorsDark.backgroundElevated,
                  ]
                : [AppColors.backgroundLight, AppColors.cardWhite],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight:
                    MediaQuery.of(context).size.height -
                    MediaQuery.of(context).padding.vertical,
              ),
              child: Column(
                children: [
                  // Welcome Section
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                            boxShadow: AppShadows.cardShadow,
                          ),
                          child: Icon(
                            Icons.verified_rounded,
                            size: 48,
                            color: theme.colorScheme.onPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Verify OTP',
                          style: AppTypography.displaySmall.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          widget.isSignUp
                              ? 'We sent a verification code to your phone'
                              : 'Enter the OTP sent to your phone',
                          style: AppTypography.bodyMedium.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // OTP Form Section
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      boxShadow: AppShadows.cardShadow,
                    ),
                    child: Column(
                      children: [
                        // OTP Sent Message
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.phone_iphone_rounded,
                                color: theme.colorScheme.onPrimaryContainer,
                                size: 20,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'OTP sent to ${_getMaskedPhoneNumber()}',
                                      style: AppTypography.bodyMedium.copyWith(
                                        color: theme
                                            .colorScheme
                                            .onPrimaryContainer,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    if (_isLoading && !_otpSent)
                                      Text(
                                        'Sending OTP...',
                                        style: AppTypography.bodySmall.copyWith(
                                          color: theme
                                              .colorScheme
                                              .onPrimaryContainer
                                              .withOpacity(0.7),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        // OTP Input Fields
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(
                            6,
                            (index) => _buildOTPInput(index),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        // Verify Button
                        _buildVerifyButton(),

                        const SizedBox(height: AppSpacing.lg),

                        // Resend OTP
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Didn't receive code?",
                              style: AppTypography.bodyMedium.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            TextButton(
                              onPressed: _isLoading ? null : _resendOTP,
                              child: Text(
                                'Resend OTP',
                                style: AppTypography.labelLarge.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVerifyButton() {
    final theme = Theme.of(context);

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: AnimatedScaleButton(
        onTap: _isLoading ? null : _verifyOTP,
        child: Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            color: _isLoading
                ? theme.colorScheme.primary.withOpacity(0.6)
                : theme.colorScheme.primary,
            borderRadius: BorderRadius.circular(AppRadius.md),
            boxShadow: AppShadows.cardShadow,
          ),
          child: _isLoading
              ? Center(
                  child: SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(
                        theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      widget.isSignUp ? 'Create Account' : 'Verify & Login',
                      style: AppTypography.labelLarge.copyWith(
                        color: theme.colorScheme.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 20,
                      color: theme.colorScheme.onPrimary,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // Helper: Generate email from phone number for Firebase Auth
  String _generateEmailFromPhone(String phone) {
    // Remove + and special characters, use as email
    final cleanPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
    return '$cleanPhone@easyride.app';
  }

  // Helper: Hash password (same method as AuthService)
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  @override
  void dispose() {
    for (var controller in _otpControllers) {
      controller.dispose();
    }
    for (var focusNode in _focusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }
}
