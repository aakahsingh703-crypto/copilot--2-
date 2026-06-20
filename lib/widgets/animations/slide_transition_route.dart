import 'package:flutter/material.dart';

/// Custom page route with slide transition
class SlideTransitionRoute extends PageRouteBuilder {
  final Widget page;
  final SlideDirection direction;

  SlideTransitionRoute({
    required this.page,
    this.direction = SlideDirection.rightToLeft,
  }) : super(
         pageBuilder: (context, animation, secondaryAnimation) => page,
         transitionDuration: const Duration(milliseconds: 300),
         reverseTransitionDuration: const Duration(milliseconds: 300),
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           final offset = _getOffset(direction);
           final begin = offset;
           const end = Offset.zero;
           final curve = Curves.easeOutCubic;

           final tween = Tween(begin: begin, end: end);
           final curvedAnimation = CurvedAnimation(
             parent: animation,
             curve: curve,
           );

           return SlideTransition(
             position: tween.animate(curvedAnimation),
             child: FadeTransition(opacity: animation, child: child),
           );
         },
       );

  static Offset _getOffset(SlideDirection direction) {
    switch (direction) {
      case SlideDirection.rightToLeft:
        return const Offset(1.0, 0.0);
      case SlideDirection.leftToRight:
        return const Offset(-1.0, 0.0);
      case SlideDirection.bottomToTop:
        return const Offset(0.0, 1.0);
      case SlideDirection.topToBottom:
        return const Offset(0.0, -1.0);
    }
  }
}

enum SlideDirection { rightToLeft, leftToRight, bottomToTop, topToBottom }
