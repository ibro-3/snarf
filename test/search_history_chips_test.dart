import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snarf/features/download/presentation/widgets/search_history_chips.dart';
import 'package:snarf/l10n/app_localizations.dart';

void main() {
  testWidgets('shows at most maxVisible chips and reports taps', (
    tester,
  ) async {
    String? selected;
    var cleared = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SearchHistoryChips(
            items: const [
              'https://a.test/1',
              'https://a.test/2',
              'https://a.test/3',
            ],
            maxVisible: 2,
            onSelected: (value) => selected = value,
            onClear: () => cleared = true,
          ),
        ),
      ),
    );

    expect(find.byType(ActionChip), findsNWidgets(2));
    await tester.tap(find.text('https://a.test/1'));
    expect(selected, 'https://a.test/1');
    await tester.tap(find.byIcon(Icons.clear_all));
    expect(cleared, isTrue);
  });
}
