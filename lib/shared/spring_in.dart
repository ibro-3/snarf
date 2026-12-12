import 'dart:async';

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_tokens.dart';

/// A short, one-shot Material spring entrance for hero moments.
///
/// Uses the real `Springs.expressiveDefaultSpatial` token from `material_ui`
/// (stiffness 380, damping ratio 0.8) through a [SpringSimulation]. Spatial
/// motion is allowed to overshoot; opacity uses the effects spring instead.
///
/// An optional [delay] postpones the entrance without changing its motion,
/// which is how [SpringStagger] sequences a list of items.
class SpringIn extends StatefulWidget {
  const SpringIn({
    super.key,
    this.delay = Duration.zero,
    required this.child,
  });

  /// How long to wait before starting the spring entrance.
  final Duration delay;

  final Widget child;

  @override
  State<SpringIn> createState() => _SpringInState();
}

class _SpringInState extends State<SpringIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _start();
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) _start();
      });
    }
  }

  void _start() {
    _controller.animateWith(SpringSimulation(AppMotion.spatial, 0, 1, 0));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // My design decision (M3 publishes no reduce-motion scheme-swap rule):
    // skip the hero entrance entirely when the platform asks for less motion.
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final scale = 0.88 + (0.12 * _controller.value);
        // Uniform scale (all three axes) so the transform reads as a single
        // spring value; Transform.scale leaves z at 1.
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.diagonal3Values(scale, scale, scale),
          child: Opacity(
            opacity: _controller.value.clamp(0.0, 1.0),
            child: child,
          ),
        );
      },
    );
  }
}

/// Sequences a list of [SpringIn] entrances, one [step] apart per [index].
///
/// The effective index is capped at [_maxStaggerIndex] so the tail of a long
/// list does not wait seconds for its entrance.
class SpringStagger extends StatelessWidget {
  const SpringStagger({
    super.key,
    required this.index,
    this.step = const Duration(milliseconds: 40),
    required this.child,
  });

  /// Position in the list; later items start later.
  final int index;

  /// Delay added per index.
  final Duration step;

  final Widget child;

  static const int _maxStaggerIndex = 12;

  @override
  Widget build(BuildContext context) {
    return SpringIn(
      delay: step * index.clamp(0, _maxStaggerIndex),
      child: child,
    );
  }
}

/// A linear progress bar whose value springs to each new target.
///
/// The effects spring is used because progress is a value change, not a
/// spatial move: effects springs never overshoot past the target.
class SpringProgressBar extends StatefulWidget {
  const SpringProgressBar({
    super.key,
    this.value,
    this.height = AppTokens.progressThickness,
  });

  /// Progress in the range 0..1, or null for an indeterminate bar.
  final double? value;

  /// Thickness of the bar.
  final double height;

  @override
  State<SpringProgressBar> createState() => _SpringProgressBarState();
}

class _SpringProgressBarState extends State<SpringProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(
      vsync: this,
      value: widget.value ?? 0,
    );
  }

  @override
  void didUpdateWidget(covariant SpringProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = widget.value;
    if (target == null) {
      _controller.stop();
      return;
    }
    if (target == oldWidget.value) return;
    _controller.animateWith(
      SpringSimulation(AppMotion.effects, _controller.value, target, 0),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final value = widget.value;
    return ClipRRect(
      borderRadius: AppTokens.radiusFull,
      child: SizedBox(
        height: widget.height,
        child: reduceMotion || value == null
            ? LinearProgressIndicator(
                value: value,
                minHeight: widget.height,
              )
            : AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => LinearProgressIndicator(
                  value: _controller.value.clamp(0.0, 1.0),
                  minHeight: widget.height,
                ),
              ),
      ),
    );
  }
}

/// An icon that springs in whenever it changes.
///
/// The [ValueKey] on the icon restarts the [SpringIn] entrance on a swap, so a
/// pause → check transition reads as a small spatial pop.
class SpringStatusIcon extends StatelessWidget {
  const SpringStatusIcon({
    super.key,
    required this.icon,
    required this.color,
    this.size = 24,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Icon(icon, color: color, size: size);
    }
    return SizedBox(
      width: size,
      height: size,
      child: SpringIn(
        key: ValueKey(icon),
        child: Icon(icon, color: color, size: size),
      ),
    );
  }
}
