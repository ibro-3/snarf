import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snarf/core/providers.dart';
import 'package:snarf/core/theme/app_theme.dart';
import 'package:snarf/features/download/data/download_repository.dart';
import 'package:snarf/features/download/data/download_task.dart';
import 'package:snarf/features/download/data/search_history_repository.dart';
import 'package:snarf/features/download/data/video_info.dart';
import 'package:snarf/features/download/data/download_config.dart';
import 'package:snarf/features/download/data/yt_dlp_service.dart';
import 'package:snarf/features/download/presentation/download_screen.dart';
import 'package:snarf/features/library/presentation/library_screen.dart';
import 'package:snarf/features/settings/data/app_settings.dart';
import 'package:snarf/features/settings/data/settings_repository.dart';
import 'package:snarf/features/settings/presentation/settings_group_screen.dart';
import 'package:snarf/features/settings/presentation/settings_groups.dart';
import 'package:snarf/features/settings/presentation/settings_screen.dart';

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
  Future<AppSettings> load() async => const AppSettings();
}

/// Settings repository whose load completes only when the test says so.
class _DelayedSettingsRepository extends SettingsRepository {
  _DelayedSettingsRepository()
    : super(directoryFactory: () async => Directory.systemTemp);

  final Completer<AppSettings> completer = Completer<AppSettings>();

  @override
  Future<AppSettings> load() => completer.future;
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
  Future<VideoInfo> inspect(String url, {required String binaryPath}) async =>
      throw UnimplementedError();

  @override
  Future<PlaylistInfo> inspectPlaylist(
    String url, {
    required String binaryPath,
  }) async => throw UnimplementedError();

  @override
  Stream<DownloadProgress> download(DownloadRequest request) async* {}

  @override
  Future<void> cancel(String taskId) async {}

  @override
  Future<String?> resolveBinary(String configuredPath) async => null;

  @override
  Future<ProcessResult> updateBinary(String binaryPath) async =>
      ProcessResult(0, 0, '', '');
}

void main() {
  final overrides = [
    downloadRepositoryProvider.overrideWithValue(_FakeDownloadRepository()),
    searchHistoryRepositoryProvider.overrideWithValue(
      _FakeSearchHistoryRepository(),
    ),
    settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepository()),
    snarfServiceProvider.overrideWithValue(_FakeSnarfService()),
  ];

  Future<void> pumpDownloadScreen(
    WidgetTester tester,
    SettingsRepository settingsRepository,
  ) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        downloadRepositoryProvider.overrideWithValue(_FakeDownloadRepository()),
        searchHistoryRepositoryProvider.overrideWithValue(
          _FakeSearchHistoryRepository(),
        ),
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
        snarfServiceProvider.overrideWithValue(_FakeSnarfService()),
      ],
      child: MaterialApp(
        theme: AppTheme.build(
          brightness: Brightness.light,
          dynamicScheme: null,
          dynamicColor: false,
        ),
        home: const Scaffold(body: DownloadScreen()),
      ),
    ),
  );

  testWidgets('returning user never sees the welcome sheet', (tester) async {
    final settingsRepository = _DelayedSettingsRepository();
    await pumpDownloadScreen(tester, settingsRepository);
    await tester.pump();
    // Settings are still loading: the welcome sheet must not show yet.
    expect(find.text('Welcome to Snarf'), findsNothing);

    settingsRepository.completer.complete(
      const AppSettings(onboardingDone: true),
    );
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Snarf'), findsNothing);
  });

  testWidgets('first run shows the welcome sheet after settings load', (
    tester,
  ) async {
    final settingsRepository = _DelayedSettingsRepository();
    await pumpDownloadScreen(tester, settingsRepository);
    await tester.pump();
    expect(find.text('Welcome to Snarf'), findsNothing);

    settingsRepository.completer.complete(const AppSettings());
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Snarf'), findsOneWidget);
  });

  testWidgets('download screen renders the hero form and activity pane', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.build(
            brightness: Brightness.light,
            dynamicScheme: null,
            dynamicColor: false,
          ),
          home: const Scaffold(body: DownloadScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Download a video'), findsOneWidget);
    expect(find.text('Video URL'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);
  });

  testWidgets('settings hub lists every group', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.build(
            brightness: Brightness.light,
            dynamicScheme: null,
            dynamicColor: false,
          ),
          home: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Downloads'), findsOneWidget);
    expect(find.text('Quality & processing'), findsOneWidget);
    expect(find.text('Engine & updates'), findsOneWidget);
    expect(find.text('Advanced'), findsOneWidget);
  });

  testWidgets('settings aria2c toggle flips the stored preference', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.build(
            brightness: Brightness.light,
            dynamicScheme: null,
            dynamicColor: false,
          ),
          home: const SettingsGroupScreen(group: SettingsGroup.engine),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final tile = find.ancestor(
      of: find.text('Use aria2c downloader'),
      matching: find.byType(SwitchListTile),
    );
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);

    await tester.tap(find.descendant(of: tile, matching: find.byType(Switch)));
    await tester.pumpAndSettle();

    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
  });

  testWidgets(
    'library combines sorting, direction and filter in one dropdown',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides,
          child: MaterialApp(
            theme: AppTheme.build(
              brightness: Brightness.light,
              dynamicScheme: null,
              dynamicColor: false,
            ),
            home: const Scaffold(body: LibraryScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No display/layout button was added back; sorting has its own menu.
      expect(find.byTooltip('Sort downloads'), findsOneWidget);

      // Filters are reverted to buttons (chips) below the search bar.
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Video'), findsOneWidget);
      expect(find.text('Audio'), findsOneWidget);

      await tester.tap(find.byTooltip('Sort downloads'));
      await tester.pumpAndSettle();

      // Sort keys in the menu...
      expect(find.byIcon(Icons.storage_outlined), findsOneWidget);
      // ...with Ascending and Descending split into separate entries.
      expect(find.text('Ascending'), findsOneWidget);
      expect(find.text('Descending'), findsOneWidget);
      // Filters are NOT in the sorting menu.
      expect(find.text('Video'), findsOneWidget); // still the chip below

      // closeOnActivate: false — choosing an option does NOT close the menu.
      await tester.tap(find.text('Descending'));
      await tester.pumpAndSettle();
      expect(find.text('Ascending'), findsOneWidget);
    },
  );

  testWidgets('update manager lists every bundled component', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.build(
            brightness: Brightness.light,
            dynamicScheme: null,
            dynamicColor: false,
          ),
          home: const SettingsGroupScreen(group: SettingsGroup.engine),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage updates'));
    await tester.pumpAndSettle();

    expect(find.text('Component updates'), findsOneWidget);
    expect(find.text('yt-dlp'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('aria2c'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('ffmpeg'), findsOneWidget);
    expect(find.text('aria2c'), findsOneWidget);
  });

  testWidgets('download screen renders in dark theme with RTL layout', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.build(
            brightness: Brightness.dark,
            dynamicScheme: null,
            dynamicColor: false,
          ),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: DownloadScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Download a video'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
