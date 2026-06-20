import 'package:flutter/material.dart';

/// Animated counter with number transitions
class AnimatedCounter extends ImplicitlyAnimatedWidget {
  final int value;
  final TextStyle? style;
  final String? prefix;
  final String? suffix;

  const AnimatedCounter({
    super.key,
    required this.value,
    this.style,
    this.prefix,
    this.suffix,
    super.duration = const Duration(milliseconds: 500),
    super.curve = Curves.easeOutCubic,
  });

  @override
  ImplicitlyAnimatedWidgetState<AnimatedCounter> createState() =>
      _AnimatedCounterState();
}

class _AnimatedCounterState extends AnimatedWidgetBaseState<AnimatedCounter> {
  IntTween? _value;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _value =
        visitor(
              _value,
              widget.value,
              (dynamic value) => IntTween(begin: value as int),
            )
            as IntTween?;
  }

  @override
  Widget build(BuildContext context) {
    final displayValue = _value?.evaluate(animation) ?? widget.value;
    return Text(
      '${widget.prefix ?? ''}$displayValue${widget.suffix ?? ''}',
      style: widget.style,
    );
  }
}
