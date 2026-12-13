import 'package:material_ui/material_ui.dart';

import '../core/theme/brand.dart';

/// The Snarf brand mark: a play pebble with a bite taken out of it.
///
/// My design decision (not in M3): M3 defines color roles and component
/// shapes, not a brand mark. The mark is drawn in normalized coordinates on a
/// unit square so the same geometry scales from a 24dp navigation glyph to a
/// 96dp splash mark, and is the reference for the launcher icon:
/// - orange bite disc, center `(0.78, 0.22)`, radius `0.20`;
/// - pebble: rounded rect inset `0.08` with corner radius `0.26`;
/// - rounded play triangle `(0.38, 0.34) → (0.38, 0.70) → (0.68, 0.52)`,
///   subtracted from the pebble as negative space.
class SnarfMark extends StatelessWidget {
  const SnarfMark({
    super.key,
    this.size = 24,
    this.markColor,
    this.biteColor,
    this.monochrome = false,
  });

  /// Width and height of the mark, in logical pixels.
  final double size;

  /// Color of the pebble; defaults to `colorScheme.primary`.
  final Color? markColor;

  /// Color of the bite disc; defaults to [Brand.bite].
  final Color? biteColor;

  /// Draws only the bitten-play silhouette in [markColor], without the bite
  /// disc, for themed or tinted contexts.
  final bool monochrome;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _SnarfMarkPainter(
          markColor: markColor ?? scheme.primary,
          biteColor: biteColor ?? Brand.bite,
          monochrome: monochrome,
        ),
      ),
    );
  }
}

class _SnarfMarkPainter extends CustomPainter {
  const _SnarfMarkPainter({
    required this.markColor,
    required this.biteColor,
    required this.monochrome,
  });

  final Color markColor;
  final Color biteColor;
  final bool monochrome;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    if (side <= 0) return;

    // Normalized design space: each coordinate is a fraction of `side`.
    Offset at(double x, double y) => Offset(x * side, y * side);

    final pebble = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0.08 * side, 0.08 * side, 0.84 * side, 0.84 * side),
          Radius.circular(0.26 * side),
        ),
      );
    final bite = Path()
      ..addOval(Rect.fromCircle(center: at(0.78, 0.22), radius: 0.20 * side));
    final play = _roundedPolygon([
      at(0.38, 0.34),
      at(0.38, 0.70),
      at(0.68, 0.52),
    ], 0.03 * side);

    final paint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;

    // The disc sits behind the pebble, so only the bite crescent shows
    // through the hole cut in the pebble.
    if (!monochrome) {
      canvas.drawPath(bite, paint..color = biteColor);
    }
    final silhouette = Path.combine(
      PathOperation.difference,
      Path.combine(PathOperation.difference, pebble, bite),
      play,
    );
    canvas.drawPath(silhouette, paint..color = markColor);
  }

  /// Rounded polygon with a quadratic corner of [radius] at each vertex.
  Path _roundedPolygon(List<Offset> vertices, double radius) {
    final path = Path();
    final count = vertices.length;

    Offset towards(Offset from, Offset to) {
      final delta = to - from;
      final length = delta.distance;
      if (length == 0) return from;
      return from + delta * (radius / length);
    }

    final start = towards(vertices.first, vertices[1]);
    path.moveTo(start.dx, start.dy);
    for (var i = 1; i <= count; i++) {
      final vertex = vertices[i % count];
      final previous = vertices[(i - 1) % count];
      final next = vertices[(i + 1) % count];
      final entry = towards(vertex, previous);
      final exit = towards(vertex, next);
      path.lineTo(entry.dx, entry.dy);
      path.quadraticBezierTo(vertex.dx, vertex.dy, exit.dx, exit.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_SnarfMarkPainter oldDelegate) =>
      oldDelegate.markColor != markColor ||
      oldDelegate.biteColor != biteColor ||
      oldDelegate.monochrome != monochrome;
}
