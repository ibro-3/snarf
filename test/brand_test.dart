import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snarf/core/theme/brand.dart';
import 'package:snarf/core/theme/app_tokens.dart';
import 'package:snarf/shared/brand_mark.dart';
import 'package:snarf/shared/brand_wordmark.dart';

void main() {
  test('brand seed replaces the M3 default purple', () {
    expect(Brand.seed, const Color(0xFF2563EB));
    expect(AppTokens.seedColor, Brand.seed);
  });

  testWidgets('mark renders at 24 and 96 without overflow', (tester) async {
    for (final size in [24.0, 96.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(child: SnarfMark(size: size)),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(SnarfMark), findsOneWidget);
    }
  });

  testWidgets('mark paints the pebble, bite disc and play negative space', (
    tester,
  ) async {
    for (final size in [24.0, 96.0]) {
      final image = await _renderMark(tester, size: size);
      // Solid pebble, left of the play triangle.
      final pebble = await _probe(tester, image, 0.20, 0.50);
      expect(pebble, isNotNull, reason: 'pebble missing at ${size}dp');
      expect(pebble!.b, greaterThan(pebble.r));
      // The bite disc shows through the hole cut out of the pebble.
      final bite = await _probe(tester, image, 0.78, 0.22);
      expect(bite, isNotNull, reason: 'bite disc missing at ${size}dp');
      expect(bite!.r, greaterThan(bite.b));
      // The play triangle is negative space.
      expect(
        await _probe(tester, image, 0.48, 0.52),
        isNull,
        reason: 'play triangle is not a hole at ${size}dp',
      );
      image.dispose();
    }
  });

  testWidgets('monochrome draws only the silhouette', (tester) async {
    final image = await _renderMark(tester, size: 96, monochrome: true);
    // No orange bite disc: the bite stays a transparent notch.
    expect(await _probe(tester, image, 0.78, 0.22), isNull);
    final pebble = await _probe(tester, image, 0.20, 0.50);
    expect(pebble, isNotNull);
    expect(pebble!.b, greaterThan(pebble.r));
    // The play triangle is still cut out.
    expect(await _probe(tester, image, 0.48, 0.52), isNull);
    image.dispose();
  });

  testWidgets('wordmark uses the mark instead of a stock icon', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: BrandWordmark())),
    );
    expect(find.byType(SnarfMark), findsOneWidget);
    expect(find.byIcon(Icons.movie_filter_rounded), findsNothing);
  });
}

/// Renders a [SnarfMark] in isolation in known colors and returns its image.
Future<ui.Image> _renderMark(
  WidgetTester tester, {
  required double size,
  bool monochrome = false,
}) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: RepaintBoundary(
          key: key,
          child: SnarfMark(
            size: size,
            markColor: const Color(0xFF2563EB),
            biteColor: const Color(0xFFFF6B35),
            monochrome: monochrome,
          ),
        ),
      ),
    ),
  );
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late final ui.Image image;
  await tester.runAsync(() async {
    image = await boundary.toImage();
  });
  return image;
}

/// Color of the pixel at normalized `(x, y)`, or null when fully transparent.
Future<Color?> _probe(
  WidgetTester tester,
  ui.Image image,
  double x,
  double y,
) async {
  final px = (x * image.width).round();
  final py = (y * image.height).round();
  late final ByteData data;
  await tester.runAsync(() async {
    data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  });
  final offset = (py * image.width + px) * 4;
  final alpha = data.getUint8(offset + 3);
  if (alpha == 0) return null;
  return Color.fromARGB(
    alpha,
    data.getUint8(offset),
    data.getUint8(offset + 1),
    data.getUint8(offset + 2),
  );
}
