import 'dart:io';

import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snarf/core/deep_link.dart';
import 'package:snarf/core/providers.dart';
import 'package:snarf/core/router.dart';
import 'package:snarf/core/theme/app_theme.dart';
import 'package:snarf/core/theme/app_tokens.dart';
import 'package:snarf/features/download/data/download_config.dart';
import 'package:snarf/features/download/data/download_repository.dart';
import 'package:snarf/features/download/data/download_task.dart';
import 'package:snarf/features/download/data/notification_service.dart';
import 'package:snarf/features/download/data/search_history_repository.dart';
import 'package:snarf/features/download/data/video_info.dart';
import 'package:snarf/features/download/data/yt_dlp_service.dart';
import 'package:snarf/features/settings/data/app_settings.dart';
import 'package:snarf/features/settings/data/settings_repository.dart';
import 'package:snarf/features/settings/presentation/option_visibility.dart';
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

  testWidgets('the dead format toggle is not offered', (tester) async {
    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();

    router.go('/settings/group/quality');
    await tester.pumpAndSettle();

    expect(find.text('Update formats on open'), findsNothing);
    // The ARB label the toggle used to render.
    expect(find.text('Update formats when opening the card'), findsNothing);
  });

  test('backups without the removed toggle still decode', () {
    final settings = FormatSettings.fromJson(<String, Object?>{});
    expect(settings.updateFormatsOnOpen, isFalse);
  });

  test('cookies from browser is hidden only on Android', () {
    expect(showCookiesFromBrowser(TargetPlatform.android), isFalse);
    expect(showCookiesFromBrowser(TargetPlatform.linux), isTrue);
  });

  test('binary paths are hidden only on Android', () {
    expect(showBinaryPaths(TargetPlatform.android), isFalse);
    expect(showBinaryPaths(TargetPlatform.linux), isTrue);
  });

  testWidgets('the cookies-from-browser field is hidden on Android', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();

    router.go('/settings/group/network');
    await tester.pumpAndSettle();

    expect(find.text('Cookies from browser (e.g. firefox)'), findsNothing);
  });

  testWidgets('hub tiles use M3 tile roles and outline-variant dividers', (
    tester,
  ) async {
    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();
    router.go('/settings');
    await tester.pumpAndSettle();

    final l10n = lookupAppLocalizations(const Locale('en'));
    final scheme = Theme.of(
      tester.element(find.text(SettingsGroup.quality.label(l10n))),
    ).colorScheme;

    final iconSquares = find.descendant(
      of: find.byType(ListTile),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).color ==
                scheme.secondaryContainer,
      ),
    );
    expect(iconSquares, findsNWidgets(SettingsGroup.values.length));
    expect(tester.getSize(iconSquares.first), const Size(40, 40));
    expect(
      (tester.widget<Container>(iconSquares.first).decoration! as BoxDecoration)
          .borderRadius,
      BorderRadius.circular(AppTokens.radiusMd),
    );

    final title = tester.widget<Text>(
      find.text(SettingsGroup.quality.label(l10n)),
    );
    expect(title.style?.fontSize, 16); // titleMedium
    final subtitle = tester.widget<Text>(
      find.text(SettingsGroup.quality.description(l10n)),
    );
    expect(subtitle.style?.fontSize, 12); // bodySmall
    expect(subtitle.style?.color, scheme.onSurfaceVariant);

    final divider = tester.widget<Divider>(find.byType(Divider).first);
    expect(divider.color, scheme.outlineVariant);
    expect(
      find.byType(Divider),
      findsNWidgets(SettingsGroup.values.length - 1),
    );
  });

  testWidgets('hub uses the wide margin on wide windows', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();
    router.go('/settings');
    await tester.pumpAndSettle();

    final list = tester.widget<ListView>(find.byType(ListView).first);
    expect((list.padding! as EdgeInsets).left, AppTokens.wideMargin);
  });

  testWidgets('group page content is capped at 800dp and centered', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(pumpApp());
    await tester.pumpAndSettle();
    router.go('/settings/group/downloads');
    await tester.pumpAndSettle();

    final column = find
        .descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.byType(Column),
        )
        .first;
    expect(tester.getSize(column).width, 800);
    expect(tester.getTopLeft(column).dx, (1200 - 800) / 2);
  });
}
