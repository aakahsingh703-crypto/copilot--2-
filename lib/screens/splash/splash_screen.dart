import 'package:flutter/material.dart';

/// Splash screen with CoRoute logo exactly as designed
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.2, 1.0, curve: Curves.elasticOut),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Opacity(
            opacity: _fadeAnimation.value,
            child: Center(
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: const _CoRouteLogo(),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Custom widget that recreates the CoRoute logo exactly
class _CoRouteLogo extends StatelessWidget {
  const _CoRouteLogo();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Car icon
        CustomPaint(size: const Size(60, 40), painter: _CarIconPainter()),
        const SizedBox(width: 16),
        // Text content
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // COROUTE text with blue CO and white ROUTE
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'CO',
                    style: const TextStyle(
                      color: Color(0xFF2196F3), // Vibrant blue
                      fontSize: 32,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Roboto',
                      letterSpacing: 0.5,
                    ),
                  ),
                  TextSpan(
                    text: 'ROUTE',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Roboto',
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            // Tagline
            const Text(
              'YOUR JOURNEY, TOGETHER',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w400,
                fontFamily: 'Roboto',
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Custom painter for the car icon (white silhouette)
class _CarIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    // Car body - upper body (roof and windshield area)
    // Simple trapezoid shape for the car body
    final carBodyPath = Path()
      ..moveTo(size.width * 0.1, size.height * 0.5) // Bottom left
      ..lineTo(size.width * 0.1, size.height * 0.15) // Top left
      ..lineTo(size.width * 0.5, size.height * 0.05) // Top center (peak)
      ..lineTo(size.width * 0.9, size.height * 0.15) // Top right
      ..lineTo(size.width * 0.9, size.height * 0.5) // Bottom right
      ..close();

    canvas.drawPath(carBodyPath, paint);

    // Front wheel (solid white circle)
    canvas.drawCircle(
      Offset(size.width * 0.25, size.height * 0.65),
      size.height * 0.12,
      paint,
    );

    // Rear wheel (solid white circle)
    canvas.drawCircle(
      Offset(size.width * 0.75, size.height * 0.65),
      size.height * 0.12,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
