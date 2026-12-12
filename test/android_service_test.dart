import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snarf/features/download/data/android_notification_service.dart';
import 'package:snarf/features/download/data/direct_download_service.dart';
import 'package:snarf/features/download/data/yt_dlp_service.dart';

Future<void> sendNotificationAction(
  TestDefaultBinaryMessengerBinding binding,
  String action,
  String taskId,
) {
  return binding.defaultBinaryMessenger.handlePlatformMessage(
    'com.ibro3.snarf/platform',
    const StandardMethodCodec().encodeMethodCall(
      MethodCall('onNotificationAction', {'action': action, 'taskId': taskId}),
    ),
    (_) {},
  );
}

void main() {
  test(
    'downloads a direct media URL and reports its final file path',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async => server.close());
      server.listen((request) async {
        request.response.headers.contentType = ContentType('video', 'mp4');
        request.response.contentLength = 4;
        request.response.add([1, 2, 3, 4]);
        await request.response.close();
      });

      final directory = await Directory.systemTemp.createTemp('ytdlp-direct-');
      addTearDown(() => directory.delete(recursive: true));
      final service = DirectDownloadService();
      final uri = 'http://${server.address.host}:${server.port}/clip.mp4';

      final info = await service.inspect(uri, binaryPath: 'unused');
      expect(info.formats.single.id, 'direct');
      expect(info.formats.single.extension, 'mp4');
      expect(info.formats.single.fileSizeBytes, 4);

      final events = await service
          .download(
            DownloadRequest(
              taskId: 'direct-1',
              url: uri,
              formatId: 'direct',
              outputDirectory: directory.path,
              binaryPath: 'unused',
              title: info.title,
            ),
          )
          .toList();

      expect(events.last.isFinished, isTrue);
      final file = File(events.last.filePath!);
      expect(await file.readAsBytes(), [1, 2, 3, 4]);
    },
  );

  test('rejects a site URL that needs yt-dlp', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() async => server.close());
    server.listen((request) async {
      request.response.headers.contentType = ContentType.text;
      await request.response.close();
    });
    final service = DirectDownloadService();
    final uri = 'http://${server.address.host}:${server.port}/watch?v=1';
    expect(
      service.inspect(uri, binaryPath: 'unused'),
      throwsA(isA<SnarfException>()),
    );
  });

  test('routes the open notification action', () async {
    // The channel needs a binding; initialize it here (not in main) and drop
    // the HTTP overrides it installs so the HttpServer tests keep working
    // regardless of test order.
    TestWidgetsFlutterBinding.ensureInitialized();
    addTearDown(() => HttpOverrides.global = null);
    String? opened;
    final service = AndroidNotificationService(onOpen: (id) => opened = id);
    addTearDown(service.dispose);

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'com.ibro3.snarf/platform',
          const StandardMethodCodec().encodeMethodCall(
            const MethodCall('onNotificationAction', {
              'action': 'open',
              'taskId': 't1',
            }),
          ),
          (_) {},
        );

    expect(opened, 't1');
  });

  test('buffers the open action until onOpen is assigned', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    addTearDown(() => HttpOverrides.global = null);
    final service = AndroidNotificationService();
    addTearDown(service.dispose);

    // The action can arrive before DownloadController has wired its callback.
    await sendNotificationAction(
      TestDefaultBinaryMessengerBinding.instance,
      'open',
      't2',
    );

    String? opened;
    service.onOpen = (id) => opened = id;

    expect(opened, 't2');
  });

  test('buffers the retry action until onRetry is assigned', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    addTearDown(() => HttpOverrides.global = null);
    final service = AndroidNotificationService();
    addTearDown(service.dispose);

    await sendNotificationAction(
      TestDefaultBinaryMessengerBinding.instance,
      'retry',
      't3',
    );

    String? retried;
    service.onRetry = (id) => retried = id;

    expect(retried, 't3');
  });
}
