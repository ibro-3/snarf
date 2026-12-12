import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snarf/core/theme/brand.dart';
import 'package:snarf/core/theme/app_tokens.dart';
import 'package:snarf/shared/brand_wordmark.dart';

void main() {
  test('brand seed replaces the M3 default purple', () {
    expect(Brand.seed, const Color(0xFF2563EB));
    expect(AppTokens.seedColor, Brand.seed);
  });

  testWidgets('wordmark renders the brand name', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: BrandWordmark())),
    );
    expect(find.text('Snarf'), findsOneWidget);
    expect(find.byIcon(Icons.movie_filter_rounded), findsOneWidget);
  });
}
