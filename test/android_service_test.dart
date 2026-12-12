import 'dart:io';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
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
  // Declaring the widget test below initializes the binding (and its mock
  // HttpOverrides) before any test runs, which would break the real
  // HttpServer used by the download tests. No test here needs the mock.
  setUp(() => HttpOverrides.global = null);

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
    TestWidgetsFlutterBinding.ensureInitialized();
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

    // Flushed asynchronously: assigning during a build must not navigate or
    // mutate providers synchronously.
    expect(opened, isNull);
    await pumpEventQueue();
    expect(opened, 't2');
  });

  test('buffers the retry action until onRetry is assigned', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final service = AndroidNotificationService();
    addTearDown(service.dispose);

    await sendNotificationAction(
      TestDefaultBinaryMessengerBinding.instance,
      'retry',
      't3',
    );

    String? retried;
    service.onRetry = (id) => retried = id;

    expect(retried, isNull);
    await pumpEventQueue();
    expect(retried, 't3');
  });

  test('keeps the buffered action when the callback throws', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final service = AndroidNotificationService();
    addTearDown(service.dispose);

    await sendNotificationAction(
      TestDefaultBinaryMessengerBinding.instance,
      'open',
      't4',
    );

    service.onOpen = (_) => throw StateError('boom');
    await pumpEventQueue();

    String? opened;
    service.onOpen = (id) => opened = id;
    await pumpEventQueue();

    expect(opened, 't4');
  });

  testWidgets('flushes a buffered action outside the build phase', (
    tester,
  ) async {
    final service = AndroidNotificationService();
    addTearDown(service.dispose);
    await sendNotificationAction(
      TestDefaultBinaryMessengerBinding.instance,
      'open',
      't5',
    );

    String? opened;
    SchedulerPhase? phase;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          service.onOpen = (id) {
            opened = id;
            phase = SchedulerBinding.instance.schedulerPhase;
          };
          // The setter must never invoke the callback synchronously in build.
          expect(opened, isNull);
          return const SizedBox();
        },
      ),
    );

    await tester.pump();
    expect(opened, 't5');
    expect(phase, isNot(SchedulerPhase.persistentCallbacks));
  });
}
