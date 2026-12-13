import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snarf/core/deep_link.dart';
import 'package:snarf/core/providers.dart';
import 'package:snarf/core/router.dart';
import 'package:snarf/core/theme/app_theme.dart';
import 'package:snarf/features/download/data/download_repository.dart';
import 'package:snarf/features/download/data/download_task.dart';
import 'package:snarf/features/download/data/notification_service.dart';
import 'package:snarf/features/download/data/search_history_repository.dart';
import 'package:snarf/features/download/data/video_info.dart';
import 'package:snarf/features/download/data/download_config.dart';
import 'package:snarf/features/download/data/yt_dlp_service.dart';
import 'package:snarf/features/download/presentation/download_screen.dart';
import 'package:snarf/features/library/presentation/library_screen.dart';
import 'package:snarf/features/library/presentation/media_player_screen.dart';
import 'package:snarf/features/settings/data/app_settings.dart';
import 'package:snarf/features/settings/data/settings_repository.dart';
import 'package:snarf/features/settings/presentation/settings_screen.dart';
import 'package:snarf/shared/brand_mark.dart';

class _FakeDownloadRepository extends DownloadRepository {
  _FakeDownloadRepository()
    : super(directoryFactory: () async => Directory.systemTemp);

  @override
  Future<List<DownloadTask>> load() async => const [];
}

class _FakeSettingsRepository extends SettingsRepository {
  _FakeSettingsRepository()
    : super(directoryFactory: () async => Directory.systemTemp);

  // A returning user: the first-run welcome sheet has its own tests, and its
  // library icon would duplicate the shell's top-right destination.
  @override
  Future<AppSettings> load() async => const AppSettings(onboardingDone: true);
}

class _TasksRepo extends DownloadRepository {
  _TasksRepo(this.tasks)
    : super(directoryFactory: () async => Directory.systemTemp);

  final List<DownloadTask> tasks;

  @override
  Future<List<DownloadTask>> load() async => tasks;
}

class _FakeSearchHistoryRepository extends SearchHistoryRepository {
  _FakeSearchHistoryRepository()
    : super(directoryFactory: () async => Directory.systemTemp);

  @override
  Future<List<String>> load() async => const [];

  @override
  Future<void> save(List<String> history) async {}
}

class _FakeSnarfService implements SnarfService {
  @override
  Future<VideoInfo> inspectWithConfig(
    String url, {
    required String binaryPath,
    DownloadConfig? config,
  }) => inspect(url, binaryPath: binaryPath);

  @override
  Future<String> runCommand(
    String args, {
    String? url,
    String? binaryPath,
  }) async => '';

  @override
  Future<PlaylistInfo> inspectPlaylistWithConfig(
    String url, {
    required String binaryPath,
    DownloadConfig? config,
  }) => inspectPlaylist(url, binaryPath: binaryPath);

  @override
  Future<List<VideoInfo>> search(
    String searchUrl, {
    required String binaryPath,
    DownloadConfig? config,
  }) async => const <VideoInfo>[];
  @override
  Future<void> cancel(String taskId) async {}

  @override
  Stream<DownloadProgress> download(DownloadRequest request) async* {}

  @override
  Future<VideoInfo> inspect(String url, {required String binaryPath}) async =>
      throw UnimplementedError();

  @override
  Future<PlaylistInfo> inspectPlaylist(
    String url, {
    required String binaryPath,
  }) async => throw UnimplementedError();

  @override
  Future<String?> resolveBinary(String configuredPath) async => null;

  @override
  Future<ProcessResult> updateBinary(String binaryPath) async =>
      ProcessResult(0, 0, '', '');
}

final _overrides = [
  downloadRepositoryProvider.overrideWithValue(_FakeDownloadRepository()),
  searchHistoryRepositoryProvider.overrideWithValue(
    _FakeSearchHistoryRepository(),
  ),
  settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepository()),
  snarfServiceProvider.overrideWithValue(_FakeSnarfService()),
  notificationServiceProvider.overrideWithValue(
    const NoopNotificationService(),
  ),
];

/// A finished document: the player renders its unavailable state without
/// initializing the real video_player plugin in widget tests.
final _pdfTask = DownloadTask(
  id: 'task-1',
  url: 'https://example.test/document',
  title: 'A saved document',
  formatId: 'best',
  status: DownloadStatus.completed,
  createdAt: DateTime.utc(2026, 11, 27),
  progress: 1,
  filePath: '/tmp/document.pdf',
);

Future<GoRouter> _pumpPlayer(WidgetTester tester, DownloadTask task) async {
  final container = ProviderContainer(
    overrides: [
      downloadRepositoryProvider.overrideWithValue(_TasksRepo([task])),
      searchHistoryRepositoryProvider.overrideWithValue(
        _FakeSearchHistoryRepository(),
      ),
      settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepository()),
      snarfServiceProvider.overrideWithValue(_FakeSnarfService()),
      notificationServiceProvider.overrideWithValue(
        const NoopNotificationService(),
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
  return router;
}

void main() {
  late ProviderContainer container;
  late GoRouter router;

  setUp(() {
    IncomingLink.initialUrl = null;
    container = ProviderContainer(overrides: _overrides);
    router = container.read(routerProvider);
  });

  tearDown(() => container.dispose());

  Widget pumpApp() => UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(
      theme: AppTheme.build(
        brightness: Brightness.light,
        dynamicScheme: null,
        dynamicColor: false,
      ),
      routerConfig: router,
    ),
  );

  testWidgets('initial location resolves to DownloadScreen', (tester) async {
    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();

    expect(find.byType(DownloadScreen), findsOneWidget);
    expect(find.text('Download a video'), findsOneWidget);
  });

  testWidgets('library and settings routes resolve', (tester) async {
    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();

    router.go('/library');
    await tester.pumpAndSettle();
    expect(find.byType(LibraryScreen), findsOneWidget);

    router.go('/settings');
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
  });

  testWidgets('root redirects to the download branch', (tester) async {
    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();

    router.go('/');
    await tester.pumpAndSettle();

    expect(router.state.uri.path, '/download');
    expect(find.byType(DownloadScreen), findsOneWidget);
  });

  testWidgets('wide library detail deep link selects inline', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();

    router.go('/library/task-1');
    await tester.pumpAndSettle();

    // No zero-height route is left above the shell: the path becomes the
    // inline list-detail query parameter (M3 list-detail at expanded sizes).
    expect(router.state.uri.path, '/library');
    expect(router.state.uri.queryParameters['detail'], 'task-1');
    expect(find.byType(LibraryScreen), findsOneWidget);
  });

  testWidgets('playlist deep link with an invalid URL shows 404', (
    tester,
  ) async {
    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();

    router.go('/download/playlist?url=not-a-url');
    await tester.pumpAndSettle();

    expect(find.text('Page not found'), findsOneWidget);
  });

  testWidgets('unknown route shows the 404 screen and recovers', (
    tester,
  ) async {
    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();

    router.go('/no-such-page');
    await tester.pumpAndSettle();

    expect(find.text('Page not found'), findsOneWidget);
    expect(find.text('No page matches /no-such-page.'), findsOneWidget);

    await tester.tap(find.text('Back to downloads'));
    await tester.pumpAndSettle();

    expect(find.text('Page not found'), findsNothing);
    expect(find.byType(DownloadScreen), findsOneWidget);
  });

  testWidgets('library detail is a deep-linkable route', (tester) async {
    final task = DownloadTask(
      id: 'task-1',
      url: 'https://example.test/video',
      title: 'A saved video',
      formatId: 'best',
      formatLabel: 'Best',
      status: DownloadStatus.completed,
      createdAt: DateTime.utc(2026, 11, 27),
      progress: 1,
      filePath: '/tmp/video.mp4',
    );
    final detailContainer = ProviderContainer(
      overrides: [
        downloadRepositoryProvider.overrideWithValue(_TasksRepo([task])),
        searchHistoryRepositoryProvider.overrideWithValue(
          _FakeSearchHistoryRepository(),
        ),
        settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepository()),
        snarfServiceProvider.overrideWithValue(_FakeSnarfService()),
        notificationServiceProvider.overrideWithValue(
          const NoopNotificationService(),
        ),
      ],
    );
    addTearDown(detailContainer.dispose);
    final detailRouter = detailContainer.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: detailContainer,
        child: MaterialApp.router(
          theme: AppTheme.build(
            brightness: Brightness.light,
            dynamicScheme: null,
            dynamicColor: false,
          ),
          routerConfig: detailRouter,
        ),
      ),
    );
    detailRouter.go('/library/task-1');
    await tester.pumpAndSettle();

    expect(find.text('A saved video'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Open'), findsOneWidget);
  });

  testWidgets('media player is nested under the library detail route', (
    tester,
  ) async {
    final playerRouter = await _pumpPlayer(tester, _pdfTask);
    playerRouter.go('/library/task-1/player');
    await tester.pumpAndSettle();

    expect(playerRouter.state.uri.path, '/library/task-1/player');
    expect(find.byType(MediaPlayerScreen), findsOneWidget);
    expect(find.text("Preview isn't available for this file."), findsOneWidget);
  });

  testWidgets('media player stays a real route on wide windows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final playerRouter = await _pumpPlayer(tester, _pdfTask);
    playerRouter.go('/library/task-1/player');
    await tester.pumpAndSettle();

    // The detail page's wide-window inline redirect must not swallow the
    // nested player route.
    expect(playerRouter.state.uri.path, '/library/task-1/player');
    expect(find.byType(MediaPlayerScreen), findsOneWidget);
  });

  testWidgets('a cold-start shared URL pre-fills the download form', (
    tester,
  ) async {
    IncomingLink.initialUrl = 'https://youtu.be/watch?v=abc';
    final linkContainer = ProviderContainer(overrides: _overrides);
    addTearDown(linkContainer.dispose);
    final linkRouter = linkContainer.read(routerProvider);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: linkContainer,
        child: MaterialApp.router(
          theme: AppTheme.build(
            brightness: Brightness.light,
            dynamicScheme: null,
            dynamicColor: false,
          ),
          routerConfig: linkRouter,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'https://youtu.be/watch?v=abc');
  });

  testWidgets(
    'compact shell has no bottom bar and offers top-right destinations',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(pumpApp());
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsNothing);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(SnarfMark),
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.video_library_outlined), findsOneWidget);
      expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
    },
  );

  testWidgets(
    'system back from Settings returns to Download instead of exiting',
    (tester) async {
      await tester.pumpWidget(pumpApp());
      await tester.pumpAndSettle();

      router.go('/settings');
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(DownloadScreen), findsOneWidget);
      expect(router.state.uri.path, '/download');
    },
  );

  testWidgets('wide shell keeps the navigation rail', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    // The rail owns destinations on wide windows; the Download bar must not
    // duplicate them with its own library/settings actions.
    final downloadBar = find.byType(AppBar);
    expect(
      find.descendant(
        of: downloadBar,
        matching: find.byIcon(Icons.video_library_outlined),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: downloadBar,
        matching: find.byIcon(Icons.settings_outlined),
      ),
      findsNothing,
    );
  });

  testWidgets('phone download screen uses one full-width primary action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();

    final button = find.widgetWithText(FilledButton, 'Download');
    expect(button, findsOneWidget);
    expect(tester.getSize(button).width, greaterThan(300));
  });
}
