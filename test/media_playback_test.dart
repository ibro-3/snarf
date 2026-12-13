import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snarf/core/theme/app_theme.dart';
import 'package:snarf/features/download/data/download_task.dart';
import 'package:snarf/features/library/application/media_playback.dart';
import 'package:snarf/features/library/presentation/media_player_screen.dart';

DownloadTask _task({String? filePath, String title = 'A saved document'}) {
  return DownloadTask(
    id: 'task-1',
    url: 'https://example.test/file',
    title: title,
    formatId: 'best',
    status: DownloadStatus.completed,
    createdAt: DateTime.utc(2026, 12, 1),
    progress: 1,
    filePath: filePath,
  );
}

Widget _app(Widget home) {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.build(
        brightness: Brightness.light,
        dynamicScheme: null,
        dynamicColor: false,
      ),
      home: home,
    ),
  );
}

void main() {
  test('canPreview accepts ExoPlayer media and rejects documents', () {
    expect(canPreview('/tmp/a.MP4'), isTrue);
    expect(canPreview('/tmp/a.mkv'), isTrue);
    expect(canPreview('/tmp/a.pdf'), isFalse);
    expect(canPreview('/tmp/a'), isFalse);
  });

  test('canPreview handles every supported extension case-insensitively', () {
    for (final extension in kPreviewExtensions) {
      expect(canPreview('/tmp/a.$extension'), isTrue, reason: extension);
      expect(canPreview('/tmp/a.${extension.toUpperCase()}'), isTrue);
    }
    expect(canPreview('/tmp/a.mp4.part'), isFalse);
    expect(canPreview(''), isFalse);
  });

  test('canPreviewFile requires a saved path', () {
    expect(canPreviewFile(null), isFalse);
    expect(canPreviewFile('/tmp/a.mp4'), isTrue);
    expect(canPreviewFile('/tmp/a.txt'), isFalse);
  });

  testWidgets('unsupported file renders the unavailable state, not a plugin', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(MediaPlayerScreen(task: _task(filePath: '/tmp/a.pdf'))),
    );
    await tester.pumpAndSettle();

    expect(find.text("Preview isn't available for this file."), findsOneWidget);
    expect(find.text('Open with another app'), findsOneWidget);
    expect(find.text('A saved document'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing file path renders the unavailable state', (
    tester,
  ) async {
    await tester.pumpWidget(_app(MediaPlayerScreen(task: _task())));
    await tester.pumpAndSettle();

    expect(find.text("Preview isn't available for this file."), findsOneWidget);
    expect(find.text('Open with another app'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
