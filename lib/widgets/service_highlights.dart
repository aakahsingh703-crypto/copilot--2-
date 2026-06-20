import 'package:flutter/material.dart';

/// A three-column highlights section, inspired by BlaBlaCar's info band.
/// Shows concise, reassuring messages about support, pricing and security.
class ServiceHighlights extends StatelessWidget {
  const ServiceHighlights({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurface,
    );
    final bodyStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.35,
    );

    Widget item({
      required IconData icon,
      required String title,
      required String body,
    }) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 32,
            width: 32,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: theme.colorScheme.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: titleStyle),
                const SizedBox(height: 6),
                Text(body, style: bodyStyle),
              ],
            ),
          ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 680;
          final children = [
            item(
              icon: Icons.support_agent,
              title: '🚗 Always at your service',
              body:
                  'Our CoRoute team is here 24/7 to assist you with any questions — whether through chat, email, or social media. You can also connect directly with verified members for quick help anytime.',
            ),
            const SizedBox(height: 16, width: 16),
            item(
              icon: Icons.directions_car_filled_outlined,
              title: '💸 CoRoute by your side',
              body:
                  'With CoRoute, every ride is transparent and fair. Drivers earn safely with our ₹2.5/km rate model, and passengers enjoy affordable, reliable travel. No hidden fees — just smooth journeys together.',
            ),
            const SizedBox(height: 16, width: 16),
            item(
              icon: Icons.verified_user_outlined,
              title: '🔒 100% secure and private',
              body:
                  'Your data and payments are protected with top-level encryption and secure servers in India. We ensure your personal details and trip information remain safe, private, and only in your control.',
            ),
          ];

          if (isNarrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: children[0]),
              const SizedBox(width: 20),
              Expanded(child: children[2]),
              const SizedBox(width: 20),
              Expanded(child: children[4]),
            ],
          );
        },
      ),
    );
  }
}
