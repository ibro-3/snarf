import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/fdroid.dart';
import '../../../../core/l10n.dart';
import '../../../../core/providers.dart';
import '../../../download/data/binary_resolver.dart';
import '../../application/settings_controller.dart';
import '../option_visibility.dart';
import '../settings_controls.dart';
import '../update_manager.dart';

/// Engine binaries, the aria2c downloader, updates and the PO token provider.
class EngineOptions extends ConsumerStatefulWidget {
  const EngineOptions({super.key});

  @override
  ConsumerState<EngineOptions> createState() => _EngineOptionsState();
}

class _EngineOptionsState extends ConsumerState<EngineOptions> {
  final _binaryController = TextEditingController();
  final _ffmpegController = TextEditingController();
  final _aria2cController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _binaryController.text = settings.ytDlpPath;
    _ffmpegController.text = settings.ffmpegPath;
    _aria2cController.text = settings.aria2cPath;
  }

  @override
  void dispose() {
    _binaryController.dispose();
    _ffmpegController.dispose();
    _aria2cController.dispose();
    super.dispose();
  }

  Future<void> _checkBinaries() async {
    final l10n = l10nOf(context);
    final settings = ref.read(settingsProvider);
    final ytdlp = await ref
        .read(snarfServiceProvider)
        .resolveBinary(settings.ytDlpPath);
    final results = <String>[
      ytdlp == null
          ? l10n.toolMissing('yt-dlp')
          : l10n.toolAvailable('yt-dlp', ytdlp),
    ];
    for (final tool in ['ffmpeg', 'aria2c']) {
      final path = await resolveTool(
        name: tool,
        configuredPath: tool == 'ffmpeg'
            ? settings.ffmpegPath
            : settings.aria2cPath,
        siblingOf: ytdlp,
      );
      results.add(
        path == null ? l10n.toolMissing(tool) : l10n.toolAvailable(tool, path),
      );
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(results.join('\n'))));
  }

  Future<void> _updateBinary() async {
    final settings = ref.read(settingsProvider);
    final path = await ref
        .read(snarfServiceProvider)
        .resolveBinary(settings.ytDlpPath);
    if (path == null) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10nOf(context).ytDlpNotFound)));
      }
      return;
    }
    final result = await ref.read(snarfServiceProvider).updateBinary(path);
    if (!mounted) return;
    final l10n = l10nOf(context);
    final message = result.exitCode == 0
        ? l10n.ytDlpUpToDate
        : l10n.updateFailed((result.stderr as String).trim());
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    ref.listen(settingsProvider, (previous, next) {
      if (previous?.ytDlpPath != next.ytDlpPath) {
        _binaryController.text = next.ytDlpPath;
      }
      if (previous?.ffmpegPath != next.ffmpegPath) {
        _ffmpegController.text = next.ffmpegPath;
      }
      if (previous?.aria2cPath != next.aria2cPath) {
        _aria2cController.text = next.aria2cPath;
      }
    });
    final l10n = l10nOf(context);
    final theme = Theme.of(context).textTheme;

    return settingsSection(
      context,
      title: l10n.engine,
      children: [
        if (!showBinaryPaths(defaultTargetPlatform))
          Text(
            l10n.androidEngineNote,
            style: theme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        else ...[
          TextField(
            controller: _binaryController,
            decoration: InputDecoration(
              labelText: l10n.ytDlpPath,
              hintText: l10n.autoDetect,
              prefixIcon: const Icon(Icons.terminal),
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (value) =>
                ref.read(settingsProvider.notifier).setYtDlpPath(value),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ffmpegController,
            decoration: InputDecoration(
              labelText: l10n.ffmpegPath,
              hintText: l10n.autoDetect,
              prefixIcon: const Icon(Icons.movie_creation_outlined),
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (value) =>
                ref.read(settingsProvider.notifier).setFfmpegPath(value),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _aria2cController,
            decoration: InputDecoration(
              labelText: l10n.aria2cPath,
              hintText: l10n.autoDetect,
              prefixIcon: const Icon(Icons.rocket_launch_outlined),
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (value) =>
                ref.read(settingsProvider.notifier).setAria2cPath(value),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              FilledButton.icon(
                onPressed: _checkBinaries,
                icon: const Icon(Icons.check_circle_outline),
                label: Text(l10n.check),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: _updateBinary,
                icon: const Icon(Icons.system_update_alt),
                label: Text(l10n.updateYtDlp),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            title: Text(l10n.useAria2c),
            subtitle: Text(l10n.useAria2cSubtitle),
            value: settings.useAria2c,
            onChanged: (value) =>
                ref.read(settingsProvider.notifier).setUseAria2c(value),
          ),
        ),
        const SizedBox(height: 12),
        if (!kFdroid)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => showUpdateManager(context, settings),
              icon: const Icon(Icons.system_update_alt),
              label: Text(l10n.manageUpdates),
            ),
          ),
        const SizedBox(height: 12),
        const _PoTokenSection(),
      ],
    );
  }
}

/// PO token provider toggle with status chip.
/// "My design decision (not in M3)": a local server port is assigned when the
/// toggle is enabled; yt-dlp receives `--extractor-args` for YouTube.
class _PoTokenSection extends ConsumerWidget {
  const _PoTokenSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    final l10n = l10nOf(context);
    final enabled = settings.poTokenEnabled;
    final port = settings.poTokenPort > 0 ? settings.poTokenPort : 8077;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            secondary: Icon(
              Icons.key,
              color: enabled ? scheme.primary : scheme.onSurfaceVariant,
            ),
            title: Text(l10n.poTokenProvider),
            subtitle: Text(l10n.poTokenProviderSubtitle),
            value: enabled,
            onChanged: (value) {
              ref
                  .read(settingsProvider.notifier)
                  .update(
                    (s) => s.copyWith(
                      poTokenEnabled: value,
                      poTokenPort: value
                          ? (s.poTokenPort > 0 ? s.poTokenPort : 8077)
                          : 0,
                    ),
                  );
            },
          ),
        ),
        if (enabled) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Chip(
              avatar: Icon(
                Icons.check_circle,
                size: 16,
                color: scheme.onTertiaryContainer,
              ),
              label: Text(
                l10n.poTokenActive(port),
                style: theme.bodySmall?.copyWith(
                  color: scheme.onTertiaryContainer,
                ),
              ),
              backgroundColor: scheme.tertiaryContainer,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.poTokenPortHint(port),
            style: theme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}
