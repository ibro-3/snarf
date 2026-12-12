import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/format.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/spring_in.dart';
import '../../../shared/state_view.dart';
import '../../../shared/confirm.dart';
import '../../settings/application/settings_controller.dart';
import '../data/storage_report.dart';

/// A directory or file group shown in the files manager.
class _FileEntry {
  const _FileEntry({
    required this.label,
    required this.icon,
    required this.path,
    required this.files,
  });

  final String label;
  final IconData icon;
  final String path;
  final List<File> files;

  int get sizeBytes => files.fold(0, (sum, f) {
    try {
      return sum + f.lengthSync();
    } on Object {
      return sum;
    }
  });
}

/// Files manager route: lists caches and leftover files, clear individually
/// or all at once.
/// "My design decision (not in M3)": sizes are formatted human-readable via
/// intl; the screen reuses the app's surface palette and tokens.
class FilesManagerScreen extends ConsumerStatefulWidget {
  const FilesManagerScreen({super.key});

  @override
  ConsumerState<FilesManagerScreen> createState() => _FilesManagerScreenState();
}

class _FilesManagerScreenState extends ConsumerState<FilesManagerScreen> {
  bool _clearing = false;

  /// Bumped whenever the storage scan should run again; the FutureBuilder is
  /// keyed by it so a rescan swaps in a fresh future instead of blocking the
  /// first frame.
  int _storageRefresh = 0;
  late Future<StorageReport> _storageFuture;

  @override
  void initState() {
    super.initState();
    _storageFuture = _scanStorage();
  }

  Future<StorageReport> _scanStorage() =>
      scanStorage(ref.read(settingsProvider.notifier).outputDirectory);

  void _rescanStorage() {
    setState(() {
      _storageRefresh++;
      _storageFuture = _scanStorage();
    });
  }

  Future<void> _cleanUnfinished() async {
    final freed = await deletePartFiles(
      ref.read(settingsProvider.notifier).outputDirectory,
    );
    if (!mounted) return;
    final l10n = l10nOf(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.storageFreed(AppFormat.bytes(freed, l10n)))),
    );
    _rescanStorage();
  }

  Future<List<_FileEntry>> _collectEntries() async {
    final settings = ref.read(settingsProvider);
    final entries = <_FileEntry>[];
    final labels = l10nOf(context);

    // App cache directory.
    try {
      final cache = await getTemporaryDirectory();
      final files = cache.listSync(recursive: true).whereType<File>().toList();
      entries.add(
        _FileEntry(
          label: labels.appCache,
          icon: Icons.cached,
          path: cache.path,
          files: files,
        ),
      );
    } on Object {
      // Cache dir unavailable on this platform.
    }

    // Output directory: leftover .part files.
    if (settings.outputDirectory.isNotEmpty) {
      try {
        final dir = Directory(settings.outputDirectory);
        if (await dir.exists()) {
          final files = dir
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => p.extension(f.path) == '.part')
              .toList();
          entries.add(
            _FileEntry(
              label: labels.leftoverParts,
              icon: Icons.delete_outline,
              path: settings.outputDirectory,
              files: files,
            ),
          );
        }
      } on Object {
        // Output dir unavailable.
      }
    }

    return entries;
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  Future<void> _clear(List<File> files) async {
    setState(() => _clearing = true);
    var failed = 0;
    for (final file in files) {
      try {
        if (await file.exists()) await file.delete();
      } on Object {
        // Locked or inaccessible files remain on disk; report them below.
        failed++;
      }
    }
    if (!mounted) return;
    setState(() => _clearing = false);
    if (failed > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOf(context).filesClearFailed(failed))),
      );
    }
  }

  /// Storage summary card: finished-file usage plus the unfinished `.part`
  /// files with a one-tap cleanup. The scan is resolved asynchronously so the
  /// screen's first frame never waits on disk I/O.
  Widget _storageSummary(BuildContext context) {
    final l10n = l10nOf(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return FutureBuilder<StorageReport>(
      key: ValueKey(_storageRefresh),
      future: _storageFuture,
      builder: (context, snapshot) {
        final report = snapshot.data;
        if (report == null) return const SizedBox.shrink();
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.compactMargin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.storageUsage, style: textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(
                  '${AppFormat.bytes(report.totalBytes, l10n)} · '
                  '${l10n.storageFileCount(report.fileCount)}',
                ),
                if (report.partCount > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.storageUnfinished(
                      report.partCount,
                      AppFormat.bytes(report.partBytes, l10n),
                    ),
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      icon: const Icon(Icons.cleaning_services_outlined),
                      label: Text(l10n.cleanUnfinished),
                      onPressed: _cleanUnfinished,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = l10nOf(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.filesManager),
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.compactMargin,
              AppTokens.compactMargin,
              AppTokens.compactMargin,
              0,
            ),
            child: _storageSummary(context),
          ),
          Expanded(
            child: FutureBuilder<List<_FileEntry>>(
              future: _collectEntries(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return StateView.error(
                    title: l10nOf(context).loadFailed,
                    icon: Icons.error_outline,
                  );
                }
                final entries = snapshot.data ?? [];
                return Stack(
                  children: [
                    if (entries.isEmpty && snapshot.hasData)
                      StateView.empty(
                        title: l10n.noFilesToClean,
                        icon: Icons.folder_off_outlined,
                      )
                    else
                      ListView.separated(
                        padding: const EdgeInsets.all(AppTokens.compactMargin),
                        itemCount: entries.length,
                        separatorBuilder: (_, _) =>
                            Divider(color: scheme.outlineVariant, height: 1),
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          return SpringIn(
                            child: ListTile(
                              leading: Icon(entry.icon, color: scheme.primary),
                              title: Text(entry.label),
                              subtitle: Text(
                                '${entry.path} · ${_formatSize(entry.sizeBytes)}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_sweep_outlined),
                                tooltip: l10n.clear,
                                onPressed: entry.files.isEmpty
                                    ? null
                                    : () async {
                                        await _clear(entry.files);
                                        if (context.mounted) setState(() {});
                                      },
                              ),
                            ),
                          );
                        },
                      ),
                    if (_clearing)
                      const Center(child: CircularProgressIndicator()),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final confirmed = await showConfirmDialog(
            context,
            title: l10n.clearAllCaches,
            message: l10nOf(context).confirmDelete,
            confirmLabel: l10n.clear,
            cancelLabel: l10n.cancel,
            destructive: true,
            icon: Icons.delete_sweep_outlined,
          );
          if (!confirmed || !mounted) return;
          final entries = await _collectEntries();
          await _clear(entries.expand((e) => e.files).toList());
          if (mounted) setState(() {});
        },
        icon: const Icon(Icons.delete_sweep_outlined),
        label: Text(l10n.clearAllCaches),
        backgroundColor: scheme.errorContainer,
        foregroundColor: scheme.onErrorContainer,
      ),
    );
  }
}
