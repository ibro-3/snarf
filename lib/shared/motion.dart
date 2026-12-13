import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_tokens.dart';

/// M3 fade-through between top-level destinations.
///
/// The incoming destination fades in while scaling 0.96 → 1. Opacity and scale
/// both ride the Material effects spring ([AppMotion.effects]), which is
/// critically damped, so neither value ever overshoots.
///
/// Reduce motion is honoured by swapping the child instantly, matching the
/// platform's "disable animations" setting.
class FadeThroughSwitcher extends StatelessWidget {
  const FadeThroughSwitcher({
    super.key,
    required this.index,
    required this.child,
  });

  /// Changing this value starts the fade-through.
  final int index;

  final Widget child;

  static final Animatable<double> _scale = Tween<double>(
    begin: 0.96,
    end: 1,
  );

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSwitcher(
      duration: _FadeThrough.duration,
      switchInCurve: _FadeThrough.curve,
      switchOutCurve: _FadeThrough.curve,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: animation.drive(_scale),
          child: child,
        ),
      ),
      // Only the incoming destination is mounted. The app shell carries
      // go_router's GlobalKey navigators, so keeping the outgoing copy alive
      // during the switch would put the same GlobalKey in the tree twice.
      // The outgoing entry still runs its fade internally; it is not painted.
      layoutBuilder: (currentChild, previousChildren) =>
          currentChild ?? const SizedBox.shrink(),
      child: KeyedSubtree(key: ValueKey(index), child: child),
    );
  }
}

/// Spring-derived timing for the fade-through.
///
/// [AnimatedSwitcher] needs a [Duration], so it is the effects spring's
/// settling time rather than a hand-authored number; [curve] then samples the
/// same spring across that time, keeping the motion exactly the M3 spring.
abstract final class _FadeThrough {
  static final Duration duration = _settleDuration(AppMotion.effects);
  static final Curve curve = _SpringCurve(AppMotion.effects, duration);

  static Duration _settleDuration(SpringDescription spring) {
    final simulation = SpringSimulation(spring, 0, 1, 0);
    // 1/240s is finer than any display frame; 2s is far beyond a settle.
    const step = 1 / 240;
    var seconds = 0.0;
    while (!simulation.isDone(seconds) && seconds < 2) {
      seconds += step;
    }
    return Duration(
      microseconds: (seconds * Duration.microsecondsPerSecond).round(),
    );
  }
}

/// A [Curve] that follows a [SpringDescription] over a fixed [duration].
class _SpringCurve extends Curve {
  _SpringCurve(SpringDescription spring, this.duration)
    : _simulation = SpringSimulation(spring, 0, 1, 0);

  final Duration duration;
  final SpringSimulation _simulation;

  @override
  double transformInternal(double t) {
    if (t <= 0) return 0;
    if (t >= 1) return 1;
    final seconds = t * duration.inMicroseconds / Duration.microsecondsPerSecond;
    return _simulation.x(seconds).clamp(0.0, 1.0);
  }
}
