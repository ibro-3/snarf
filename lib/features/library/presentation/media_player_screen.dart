import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../core/l10n.dart';
import '../../../core/platform.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/state_view.dart';
import '../../download/data/download_task.dart';
import '../application/media_playback.dart';

/// Android-only in-app preview for a finished media download.
///
/// Pushed on the root navigator from the library detail at
/// `/library/:id/player`, and only reachable when [AppPlatform.isAndroid] and
/// [canPreviewFile] agree. Desktop keeps the external Open action instead.
class MediaPlayerScreen extends ConsumerStatefulWidget {
  const MediaPlayerScreen({super.key, required this.task});

  final DownloadTask task;

  @override
  ConsumerState<MediaPlayerScreen> createState() => _MediaPlayerScreenState();
}

class _MediaPlayerScreenState extends ConsumerState<MediaPlayerScreen> {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _unavailable = false;

  @override
  void initState() {
    super.initState();
    final path = widget.task.filePath;
    // Never construct the platform controller for a file ExoPlayer cannot
    // open: the unsupported state renders immediately, which also keeps
    // widget tests from initializing the video_player plugin.
    if (!canPreviewFile(path)) {
      _unavailable = true;
      return;
    }
    _initialize(path!);
  }

  Future<void> _initialize(String path) async {
    final controller = VideoPlayerController.file(File(path));
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted) return;
      setState(() => _ready = true);
      await controller.play();
    } on Object catch (error) {
      // A missing file and a corrupt codec both land here; keep the message in
      // debug logs so a bug report can tell them apart.
      if (kDebugMode) debugPrint('Media preview failed for $path: $error');
      if (!mounted) return;
      setState(() => _unavailable = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _openExternally() async {
    final path = widget.task.filePath;
    if (path != null) await AppPlatform.openFile(path);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = l10nOf(context);
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(
          widget.task.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: _unavailable
          ? StateView(
              icon: Icons.videocam_off_outlined,
              iconContainer: true,
              title: l10n.previewUnavailable,
              // Nothing to hand to another app when the task has no file path.
              actionLabel: widget.task.filePath == null
                  ? null
                  : l10n.openWithAnotherApp,
              actionIcon: Icons.open_in_new,
              onAction: _openExternally,
            )
          : _ready
          ? _player(context)
          : const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _player(BuildContext context) {
    final controller = _controller!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = l10nOf(context);
    return SafeArea(
      child: ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          // Audio-only files report no video size; showing a black square
          // would look broken, so they get a plain audio placeholder.
          final hasVideo = value.size.width > 0 && value.size.height > 0;
          final duration = value.duration;
          final maxMs = duration.inMilliseconds > 0
              ? duration.inMilliseconds.toDouble()
              : 1.0;
          final positionMs = value.position.inMilliseconds
              .clamp(0, maxMs.toInt())
              .toDouble();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ColoredBox(
                  // My design decision (not in M3): media is letterboxed on
                  // black so the frame, not the surface, carries the color.
                  color: hasVideo ? Colors.black : scheme.surfaceContainerLow,
                  child: Center(
                    child: hasVideo
                        ? AspectRatio(
                            aspectRatio: value.aspectRatio,
                            child: VideoPlayer(controller),
                          )
                        : Icon(
                            Icons.audiotrack,
                            size: 64,
                            color: scheme.onSurfaceVariant,
                          ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppTokens.compactMargin,
                  0,
                  AppTokens.compactMargin,
                  AppTokens.compactMargin,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Slider(
                      value: positionMs,
                      max: maxMs,
                      semanticFormatterCallback: (value) =>
                          _clock(Duration(milliseconds: value.round())),
                      onChanged: (value) => controller.seekTo(
                        Duration(milliseconds: value.round()),
                      ),
                    ),
                    ExcludeSemantics(
                      child: Row(
                        children: [
                          Text(
                            _clock(value.position),
                            style: textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            _clock(duration),
                            style: textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTokens.radiusSm),
                    IconButton.filled(
                      tooltip: value.isPlaying ? l10n.pause : l10n.play,
                      icon: Icon(
                        value.isPlaying ? Icons.pause : Icons.play_arrow,
                      ),
                      onPressed: () => value.isPlaying
                          ? controller.pause()
                          : controller.play(),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// `mm:ss`, growing to `h:mm:ss` for long media.
  ///
  /// My design decision (not in M3): M3 defines no media-player time format;
  /// the conventional clock keeps both transport labels narrow.
  String _clock(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    final clock =
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
    return hours > 0 ? '$hours:$clock' : clock;
  }
}
