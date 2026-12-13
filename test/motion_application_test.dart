import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snarf/core/providers.dart';
import 'package:snarf/core/router.dart';
import 'package:snarf/core/theme/app_theme.dart';
import 'package:snarf/features/download/application/download_controller.dart';
import 'package:snarf/features/download/data/download_repository.dart';
import 'package:snarf/features/download/data/download_task.dart';
import 'package:snarf/features/download/presentation/widgets/active_download_card.dart';
import 'package:snarf/features/settings/data/app_settings.dart';
import 'package:snarf/features/settings/data/settings_repository.dart';
import 'package:snarf/l10n/app_localizations.dart';
import 'package:snarf/shared/motion.dart';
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

DownloadTask _completedTask() => DownloadTask(
  id: 'task-done',
  url: 'https://example.test/video',
  title: 'A finished video',
  formatId: 'best',
  status: DownloadStatus.completed,
  createdAt: DateTime.utc(2026, 12, 12),
  progress: 1,
  filePath: '/tmp/video.mp4',
);

/// Lets the test drive a completion without a real download pipeline.
class _CompletingDownloadController extends DownloadController {
  int acknowledged = 0;

  @override
  DownloadState build() => const DownloadState();

  void complete(DownloadTask task) {
    state = DownloadState(tasks: [task], lastCompletedTaskId: task.id);
  }

  @override
  void acknowledgeCompletion() {
    acknowledged++;
    state = state.copyWith(lastCompletedTaskId: null);
  }
}

class _FakeDownloadRepository extends DownloadRepository {
  _FakeDownloadRepository()
    : super(directoryFactory: () async => Directory.systemTemp);

  @override
  Future<List<DownloadTask>> load() async => const [];
}

class _FakeSettingsRepository extends SettingsRepository {
  _FakeSettingsRepository()
    : super(directoryFactory: () async => Directory.systemTemp);

  @override
  Future<AppSettings> load() async => const AppSettings(onboardingDone: true);
}

Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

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

  testWidgets('branch switch fades through and settles', (tester) async {
    await tester.pumpWidget(
      _host(const FadeThroughSwitcher(index: 0, child: Text('A'))),
    );
    await tester.pumpWidget(
      _host(const FadeThroughSwitcher(index: 1, child: Text('B'))),
    );
    await tester.pump();
    expect(find.text('B'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('A'), findsNothing);
  });

  testWidgets('reduce motion swaps instantly', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      _host(const FadeThroughSwitcher(index: 0, child: Text('A'))),
    );
    await tester.pumpWidget(
      _host(const FadeThroughSwitcher(index: 1, child: Text('B'))),
    );
    await tester.pump();
    expect(find.text('A'), findsNothing);
    expect(find.text('B'), findsOneWidget);
  });

  testWidgets('completion snackbar leads with the done status icon', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        downloadRepositoryProvider.overrideWithValue(
          _FakeDownloadRepository(),
        ),
        settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepository()),
        downloadControllerProvider.overrideWith(
          _CompletingDownloadController.new,
        ),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(routerProvider);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.build(
            brightness: Brightness.light,
            dynamicScheme: null,
            dynamicColor: false,
          ),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final controller =
        container.read(downloadControllerProvider.notifier)
            as _CompletingDownloadController;
    controller.complete(_completedTask());
    await tester.pumpAndSettle();

    final snackBar = find.byType(SnackBar);
    expect(snackBar, findsOneWidget);
    expect(
      find.descendant(of: snackBar, matching: find.byType(SpringStatusIcon)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: snackBar, matching: find.byIcon(Icons.download_done)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: snackBar, matching: find.text('A finished video')),
      findsOneWidget,
    );
    expect(controller.acknowledged, 1);

    // Let the snackbar's auto-dismiss timer fire so no timer outlives the test.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
