import 'package:flutter/services.dart';

import 'notification_service.dart';

/// Android completion alerts. The persistent progress notification belongs to
/// the foreground service; this channel posts a separate, dismissible alert
/// when a download finishes or finally fails.
///
/// Failed downloads get a **Retry** action and completed ones an **Open**
/// action; tapping either routes back to Dart via `onNotificationAction` and
/// invokes [onRetry] / [onOpen] with the task id.
class AndroidNotificationService implements NotificationService {
  AndroidNotificationService({this.onRetry, this.onOpen}) {
    _channel.setMethodCallHandler(_handleCall);
  }

  static const _channel = MethodChannel('com.ibro3.snarf/platform');

  /// Called with a task id when the user taps the notification Retry action.
  void Function(String taskId)? onRetry;

  /// Called with a task id when the user taps the notification Open action.
  void Function(String taskId)? onOpen;

  Future<Object?> _handleCall(MethodCall call) async {
    if (call.method == 'onNotificationAction') {
      final args = call.arguments;
      if (args is Map) {
        final action = args['action'];
        final taskId = args['taskId'];
        if (taskId is String) {
          if (action == 'retry') onRetry?.call(taskId);
          if (action == 'open') onOpen?.call(taskId);
        }
      }
    }
    return null;
  }

  /// Releases the static channel handler. Needed because the handler belongs
  /// to the channel, not to this instance, so a disposed service would
  /// otherwise keep receiving notification actions.
  void dispose() {
    _channel.setMethodCallHandler(null);
  }

  @override
  Future<void> initialize({String? appName}) async {
    // The POST_NOTIFICATIONS permission is requested when the foreground
    // download session starts, so no separate setup is needed here.
  }

  @override
  Future<void> notifySuccess(
    String title,
    String body, {
    String? subtitle,
    String? taskId,
  }) => _notify(
    title,
    subtitle == null ? body : '$subtitle\n$body',
    false,
    taskId: taskId,
  );

  @override
  Future<void> notifyFailure(
    String title,
    String body, {
    String? subtitle,
    String? taskId,
  }) => _notify(
    title,
    subtitle == null ? body : '$subtitle\n$body',
    true,
    taskId: taskId,
  );

  Future<void> _notify(
    String title,
    String body,
    bool failure, {
    String? taskId,
  }) async {
    try {
      await _channel.invokeMethod<void>('notifyCompletion', {
        'title': title,
        'body': body,
        'failure': failure,
        'taskId': taskId,
      });
    } on Object {
      // Notification failures must never affect the download result.
    }
  }
}
