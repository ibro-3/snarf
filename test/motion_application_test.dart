import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snarf/features/download/data/download_task.dart';
import 'package:snarf/features/download/presentation/widgets/active_download_card.dart';
import 'package:snarf/l10n/app_localizations.dart';
import 'package:snarf/shared/spring_in.dart';

DownloadTask _downloadingTask() => DownloadTask(
  id: 'task-1',
  url: 'https://example.test/video',
  title: 'A downloading video',
  formatId: 'best',
  status: DownloadStatus.downloading,
  createdAt: DateTime.utc(2026, 12, 12),
  progress: 0.4,
);

void main() {
  testWidgets('active card animates progress and status', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: ActiveDownloadCard(
              task: _downloadingTask(),
              index: 0,
              onCancel: () {},
              onRetry: () {},
              onPause: () {},
              onResume: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.byType(SpringProgressBar), findsOneWidget);
    expect(find.byType(SpringStatusIcon), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, closeTo(0.4, 0.001));
  });
}
