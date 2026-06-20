import 'package:flutter/material.dart';

/// Shows a simple snackbar prompting the user to login first
/// before performing a protected action.
/// Example: showLoginFirstSnack(context, 'post a ride');
void showLoginFirstSnack(BuildContext context, String actionText) {
  final message = 'Login first to $actionText.';
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

/// A reusable full-screen overlay to block interactions for unauthenticated users.
/// Place this as the last child in a Stack to dim the screen and prompt auth.
class LoginBlockerOverlay extends StatelessWidget {
  final String? action; // e.g., 'post a ride', 'view bookings'
  final VoidCallback? onLogin;
  final VoidCallback? onSignup;
  const LoginBlockerOverlay({super.key, this.action, this.onLogin, this.onSignup});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = 'Please login or sign up';
    final subtitle = action == null
        ? 'You need an account to continue.'
        : 'You need an account to ${action!}.';
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: false, // block touches behind
        child: Container(
          color: theme.colorScheme.scrim.withValues(alpha: 0.55),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Material(
              elevation: 8,
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.all(10),
                          child: Icon(Icons.lock_outline, color: theme.colorScheme.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text(
                                subtitle,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: onLogin,
                            child: const Text('Login'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: onSignup,
                            child: const Text('Sign Up'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

