import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n.dart';
import '../../../download/application/observe_sources_controller.dart';
import '../../../download/application/download_controller.dart';
import '../../application/settings_controller.dart';
import '../../data/backup_service.dart';
import '../settings_controls.dart';

final _backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(),
);

/// Backups, files, logs and cleanup cadence.
class StorageOptions extends ConsumerStatefulWidget {
  const StorageOptions({super.key});

  @override
  ConsumerState<StorageOptions> createState() => _StorageOptionsState();
}

class _StorageOptionsState extends ConsumerState<StorageOptions> {
  /// Serializes a full backup to the clipboard so it can be moved between
  /// devices without an OS file picker.
  Future<void> _exportBackupToClipboard() async {
    final l10n = l10nOf(context);
    final file = await ref
        .read(_backupServiceProvider)
        .createBackup(
          settings: ref.read(settingsProvider),
          tasks: ref.read(downloadControllerProvider).tasks,
          sources: ref.read(observeSourcesProvider),
          searchHistory: ref.read(downloadControllerProvider).searchHistory,
        );
    await Clipboard.setData(ClipboardData(text: await file.readAsString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.backupCopied)));
  }

  /// Reads a backup JSON from the clipboard and applies it like a file restore.
  Future<void> _importBackupFromClipboard() async {
    final l10n = l10nOf(context);
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty || !mounted) return;
    try {
      final service = ref.read(_backupServiceProvider);
      final temp = await service.importText(text);
      final payload = await service.readBackup(temp);
      await ref.read(settingsProvider.notifier).update((_) => payload.settings);
      await ref
          .read(downloadControllerProvider.notifier)
          .restoreAll(payload.tasks);
      await ref
          .read(downloadControllerProvider.notifier)
          .restoreSearchHistory(payload.searchHistory);
      await ref
          .read(observeSourcesProvider.notifier)
          .restoreAll(payload.sources);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.restoreSuccess)));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.backupImportInvalid)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final l10n = l10nOf(context);
    final behavior = settings.behavior;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        settingsSection(
          context,
          title: l10n.backupRestore,
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final file = await ref
                          .read(_backupServiceProvider)
                          .createBackup(
                            settings: ref.read(settingsProvider),
                            tasks: ref.read(downloadControllerProvider).tasks,
                            sources: ref.read(observeSourcesProvider),
                            searchHistory: ref
                                .read(downloadControllerProvider)
                                .searchHistory,
                          );
                      messenger.showSnackBar(
                        SnackBar(content: Text(l10n.backupCreated(file.path))),
                      );
                    },
                    icon: const Icon(Icons.backup_outlined),
                    label: Text(l10n.createBackup),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => showDialog(
                      context: context,
                      builder: (context) => const _RestoreDialog(),
                    ),
                    icon: const Icon(Icons.restore),
                    label: Text(l10n.restoreBackup),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _exportBackupToClipboard,
                    icon: const Icon(Icons.copy_all_outlined),
                    label: Text(l10n.exportBackupClipboard),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _importBackupFromClipboard,
                    icon: const Icon(Icons.content_paste),
                    label: Text(l10n.importBackupClipboard),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Material(
              color: Colors.transparent,
              child: SwitchListTile(
                title: Text(l10n.autoBackup),
                subtitle: Text(l10n.autoBackupSubtitle),
                value: settings.autoBackup,
                onChanged: (value) => ref
                    .read(settingsProvider.notifier)
                    .update((s) => s.copyWith(autoBackup: value)),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => context.go('/files-manager'),
                icon: const Icon(Icons.folder_open),
                label: Text(l10n.filesManager),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => context.go('/logs'),
                icon: const Icon(Icons.article_outlined),
                label: Text(l10n.logsTitle),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        settingsSection(
          context,
          title: l10n.storageUsage,
          children: [
            settingsChoice(
              context,
              label: l10n.cleanupCadence,
              value: behavior.cleanupCadence,
              options: const [
                ('', 'Off'),
                ('daily', 'Daily'),
                ('weekly', 'Weekly'),
                ('monthly', 'Monthly'),
              ],
              onChanged: (v) => ref
                  .read(settingsProvider.notifier)
                  .update(
                    (s) => s.copyWith(
                      behavior: s.behavior.copyWith(cleanupCadence: v),
                    ),
                  ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Restore dialog: lists available backups, confirms an overwrite, then
/// applies the payload to settings and the download queue.
/// "My design decision (not in M3)": restores are read from the app support
/// directory so no OS file picker is required on either platform.
class _RestoreDialog extends ConsumerStatefulWidget {
  const _RestoreDialog();

  @override
  ConsumerState<_RestoreDialog> createState() => _RestoreDialogState();
}

class _RestoreDialogState extends ConsumerState<_RestoreDialog> {
  late final Future<List<File>> _backupsFuture = ref
      .read(_backupServiceProvider)
      .listBackups();

  Future<void> _restore(File file) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = l10nOf(context);
    try {
      final payload = await ref.read(_backupServiceProvider).readBackup(file);
      await ref.read(settingsProvider.notifier).update((_) => payload.settings);
      await ref
          .read(downloadControllerProvider.notifier)
          .restoreAll(payload.tasks);
      await ref
          .read(downloadControllerProvider.notifier)
          .restoreSearchHistory(payload.searchHistory);
      await ref
          .read(observeSourcesProvider.notifier)
          .restoreAll(payload.sources);
      if (mounted) {
        Navigator.of(context).pop();
        messenger.showSnackBar(SnackBar(content: Text(l10n.restoreSuccess)));
      }
    } on Object catch (error) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.restoreFailed('$error'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = l10nOf(context);

    return AlertDialog(
      title: Text(l10n.restoreBackup),
      content: SizedBox(
        width: double.maxFinite,
        child: FutureBuilder<List<File>>(
          future: _backupsFuture,
          builder: (context, snapshot) {
            final files = snapshot.data;
            if (files == null) {
              return const SizedBox(
                height: 80,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (files.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  l10n.noBackups,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.restoreBackupBody),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: files.length,
                    separatorBuilder: (_, _) =>
                        Divider(color: scheme.outlineVariant, height: 1),
                    itemBuilder: (context, index) {
                      final file = files[index];
                      return ListTile(
                        leading: Icon(
                          Icons.backup_outlined,
                          color: scheme.primary,
                        ),
                        title: Text(
                          file.uri.pathSegments.last,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          file.lastModifiedSync().toLocal().toString(),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        onTap: () => _restore(file),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}
