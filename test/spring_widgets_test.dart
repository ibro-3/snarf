import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snarf/shared/motion.dart';
import 'package:snarf/shared/spring_in.dart';

Widget host(Widget child, {bool reduceMotion = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Scaffold(body: Center(child: child)),
  ),
);

double _scaleOf(WidgetTester tester, Finder child) {
  final transform = tester.widget<Transform>(
    find.ancestor(of: child, matching: find.byType(Transform)).first,
  );
  return transform.transform.getMaxScaleOnAxis();
}

void main() {
  testWidgets('stagger skips motion when reduce motion is on', (tester) async {
    await tester.pumpWidget(
      host(
        const SpringStagger(index: 3, child: Text('item')),
        reduceMotion: true,
      ),
    );
    expect(find.text('item'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SpringStagger),
        matching: find.byType(Transform),
      ),
      findsNothing,
    );
  });

  testWidgets('stagger delays later items', (tester) async {
    await tester.pumpWidget(
      host(const SpringStagger(index: 2, child: Text('late'))),
    );
    await tester.pump();
    expect(_scaleOf(tester, find.text('late')), closeTo(0.88, 0.01));
    await tester.pumpAndSettle();
    expect(_scaleOf(tester, find.text('late')), closeTo(1.0, 0.01));
  });

  testWidgets('progress bar springs to the new value', (tester) async {
    await tester.pumpWidget(host(const SpringProgressBar(value: 0)));
    await tester.pumpWidget(host(const SpringProgressBar(value: 0.5)));
    await tester.pumpAndSettle();
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, closeTo(0.5, 0.01));
  });

  testWidgets('status icon swaps with reduce motion', (tester) async {
    await tester.pumpWidget(
      host(
        const SpringStatusIcon(icon: Icons.pause, color: Colors.black),
        reduceMotion: true,
      ),
    );
    await tester.pumpWidget(
      host(
        const SpringStatusIcon(icon: Icons.check, color: Colors.black),
        reduceMotion: true,
      ),
    );
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('fade-through scales in from 0.96 and never overshoots', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const FadeThroughSwitcher(index: 0, child: Text('A'))),
    );
    await tester.pumpWidget(
      host(const FadeThroughSwitcher(index: 1, child: Text('B'))),
    );
    await tester.pump(const Duration(milliseconds: 16));

    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.text('B'),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    final scale = tester.widget<ScaleTransition>(
      find
          .ancestor(
            of: find.text('B'),
            matching: find.byType(ScaleTransition),
          )
          .first,
    );
    expect(fade.opacity.value, inInclusiveRange(0.0, 1.0));
    expect(scale.scale.value, inInclusiveRange(0.96, 1.0));

    await tester.pumpAndSettle();
    final settled = tester.widget<ScaleTransition>(
      find
          .ancestor(
            of: find.text('B'),
            matching: find.byType(ScaleTransition),
          )
          .first,
    );
    expect(settled.scale.value, closeTo(1.0, 0.001));
  });

  testWidgets('fade-through skips its transition with reduce motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const FadeThroughSwitcher(index: 0, child: Text('A')),
        reduceMotion: true,
      ),
    );
    await tester.pumpWidget(
      host(
        const FadeThroughSwitcher(index: 1, child: Text('B')),
        reduceMotion: true,
      ),
    );
    await tester.pump();
    expect(find.text('A'), findsNothing);
    expect(find.text('B'), findsOneWidget);
    // Scope to the switcher: MaterialApp's route transition also fades.
    final switcher = find.byType(FadeThroughSwitcher);
    expect(
      find.descendant(of: switcher, matching: find.byType(FadeTransition)),
      findsNothing,
    );
    expect(
      find.descendant(of: switcher, matching: find.byType(ScaleTransition)),
      findsNothing,
    );
  });
}
