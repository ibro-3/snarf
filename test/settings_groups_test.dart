import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snarf/core/deep_link.dart';
import 'package:snarf/core/providers.dart';
import 'package:snarf/core/router.dart';
import 'package:snarf/core/theme/app_theme.dart';
import 'package:snarf/features/download/data/download_config.dart';
import 'package:snarf/features/download/data/download_repository.dart';
import 'package:snarf/features/download/data/download_task.dart';
import 'package:snarf/features/download/data/notification_service.dart';
import 'package:snarf/features/download/data/search_history_repository.dart';
import 'package:snarf/features/download/data/video_info.dart';
import 'package:snarf/features/download/data/yt_dlp_service.dart';
import 'package:snarf/features/settings/data/app_settings.dart';
import 'package:snarf/features/settings/data/settings_repository.dart';
import 'package:snarf/features/settings/presentation/settings_group_screen.dart';
import 'package:snarf/features/settings/presentation/settings_groups.dart';
import 'package:snarf/l10n/app_localizations.dart';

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

  testWidgets('settings hub opens the quality group', (tester) async {
    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();

    router.go('/settings');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Quality & processing'));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsGroupScreen), findsOneWidget);
    expect(find.text('Embed metadata'), findsOneWidget);
  });

  testWidgets('the hub lists all seven groups', (tester) async {
    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();

    router.go('/settings');
    await tester.pumpAndSettle();

    for (final group in SettingsGroup.values) {
      expect(
        find.text(group.label(lookupAppLocalizations(const Locale('en')))),
        findsOneWidget,
        reason: '${group.name} is missing from the hub',
      );
    }
  });

  testWidgets('every group page renders', (tester) async {
    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();

    for (final group in SettingsGroup.values) {
      router.go('/settings/group/${group.name}');
      await tester.pumpAndSettle();

      expect(
        find.byType(SettingsGroupScreen),
        findsOneWidget,
        reason: group.name,
      );
      expect(tester.takeException(), isNull, reason: group.name);
    }
  });

  testWidgets('an unknown group route shows the 404 screen', (tester) async {
    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();

    router.go('/settings/group/nope');
    await tester.pumpAndSettle();

    expect(find.text('Page not found'), findsOneWidget);
  });

  test('an unknown group name is not silently mapped', () {
    expect(() => SettingsGroup.values.byName('nope'), throwsArgumentError);
  });
}
