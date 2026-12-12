import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n.dart';
import '../../../../shared/connected_button_group.dart';
import '../../application/settings_controller.dart';
import '../../data/app_settings.dart';
import '../settings_controls.dart';

/// Download behavior, the downloads shelf and the queue.
class DownloadsOptions extends ConsumerStatefulWidget {
  const DownloadsOptions({super.key});

  @override
  ConsumerState<DownloadsOptions> createState() => _DownloadsOptionsState();
}

class _DownloadsOptionsState extends ConsumerState<DownloadsOptions> {
  final _outputController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _outputController.text = ref.read(settingsProvider).outputDirectory;
  }

  @override
  void dispose() {
    _outputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    ref.listen(settingsProvider, (previous, next) {
      if (previous?.outputDirectory != next.outputDirectory) {
        _outputController.text = next.outputDirectory;
      }
    });
    final notifier = ref.read(settingsProvider.notifier);
    final l10n = l10nOf(context);
    final theme = Theme.of(context).textTheme;
    final behavior = settings.behavior;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        settingsSection(
          context,
          title: l10n.downloadSettings,
          onReset: () => notifier.update(
            (s) => s.copyWith(behavior: const BehaviorSettings()),
          ),
          children: [
            settingsChoice(
              context,
              label: l10n.preferredType,
              value: behavior.preferredDownloadType,
              options: [
                ('video', l10n.typeVideo),
                ('audio', l10n.typeAudio),
                if (settings.commandTemplates.isNotEmpty)
                  ('command', l10n.typeCommand),
              ],
              onChanged: (v) => notifier.update(
                (s) => s.copyWith(
                  behavior: s.behavior.copyWith(preferredDownloadType: v),
                ),
              ),
            ),
            settingsToggle(
              context,
              title: l10n.rememberType,
              value: behavior.rememberDownloadType,
              onChanged: (v) => notifier.update(
                (s) => s.copyWith(
                  behavior: s.behavior.copyWith(rememberDownloadType: v),
                ),
              ),
            ),
            settingsToggle(
              context,
              title: l10n.showDownloadCardSetting,
              value: behavior.showDownloadCard,
              onChanged: (v) => notifier.update(
                (s) => s.copyWith(
                  behavior: s.behavior.copyWith(showDownloadCard: v),
                ),
              ),
            ),
            settingsChoice(
              context,
              label: l10n.duplicateModeSetting,
              value: behavior.duplicateMode,
              options: [
                ('off', l10n.duplicateOff),
                ('urlType', l10n.duplicateUrlType),
                ('fullConfig', l10n.duplicateFullConfig),
                ('archive', l10n.duplicateArchive),
              ],
              onChanged: (v) => notifier.update(
                (s) =>
                    s.copyWith(behavior: s.behavior.copyWith(duplicateMode: v)),
              ),
            ),
            if (behavior.duplicateMode == 'archive')
              settingsText(
                context,
                label: l10n.archivePath,
                value: behavior.archivePath,
                onChanged: (v) => notifier.update(
                  (s) =>
                      s.copyWith(behavior: s.behavior.copyWith(archivePath: v)),
                ),
              ),
            settingsToggle(
              context,
              title: l10n.abortOnErrorSetting,
              value: behavior.abortOnError,
              onChanged: (v) => notifier.update(
                (s) =>
                    s.copyWith(behavior: s.behavior.copyWith(abortOnError: v)),
              ),
            ),
            settingsToggle(
              context,
              title: l10n.overwritesSetting,
              value: behavior.overwrites,
              onChanged: (v) => notifier.update(
                (s) => s.copyWith(behavior: s.behavior.copyWith(overwrites: v)),
              ),
            ),
            settingsToggle(
              context,
              title: l10n.logDownloadsSetting,
              value: behavior.logDownloads,
              onChanged: (v) => notifier.update(
                (s) =>
                    s.copyWith(behavior: s.behavior.copyWith(logDownloads: v)),
              ),
            ),
            settingsNumber(
              context,
              label: l10n.delayMin,
              value: behavior.delayMinSeconds,
              onChanged: (v) => notifier.update(
                (s) => s.copyWith(
                  behavior: s.behavior.copyWith(delayMinSeconds: v),
                ),
              ),
            ),
            settingsNumber(
              context,
              label: l10n.delayMax,
              value: behavior.delayMaxSeconds,
              onChanged: (v) => notifier.update(
                (s) => s.copyWith(
                  behavior: s.behavior.copyWith(delayMaxSeconds: v),
                ),
              ),
            ),
            settingsToggle(
              context,
              title: l10n.scheduleWindowSetting,
              value: behavior.scheduleWindow,
              onChanged: (v) => notifier.update(
                (s) => s.copyWith(
                  behavior: s.behavior.copyWith(scheduleWindow: v),
                ),
              ),
            ),
            if (behavior.scheduleWindow) ...[
              settingsText(
                context,
                label: l10n.windowStart,
                value: behavior.windowStart,
                onChanged: (v) => notifier.update(
                  (s) =>
                      s.copyWith(behavior: s.behavior.copyWith(windowStart: v)),
                ),
              ),
              settingsText(
                context,
                label: l10n.windowEnd,
                value: behavior.windowEnd,
                onChanged: (v) => notifier.update(
                  (s) =>
                      s.copyWith(behavior: s.behavior.copyWith(windowEnd: v)),
                ),
              ),
            ],
            settingsToggle(
              context,
              title: l10n.meteredGuard,
              value: behavior.meteredNetworkGuard,
              onChanged: (v) => notifier.update(
                (s) => s.copyWith(
                  behavior: s.behavior.copyWith(meteredNetworkGuard: v),
                ),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.tune),
              title: Text(l10n.downloadCardSections),
              subtitle: Text(l10n.downloadCardSectionsHint),
              onTap: () => _showCardSections(context, ref),
            ),
          ],
        ),
        const SizedBox(height: 24),
        settingsSection(
          context,
          title: l10n.downloadsSettings,
          children: [
            TextField(
              controller: _outputController,
              decoration: InputDecoration(
                labelText: l10n.outputFolder,
                prefixIcon: const Icon(Icons.folder_outlined),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (value) => notifier.setOutputDirectory(value),
            ),
            const SizedBox(height: 12),
            Material(
              color: Colors.transparent,
              child: SwitchListTile(
                title: Text(l10n.quickDownloadMode),
                subtitle: Text(l10n.quickDownloadModeSubtitle),
                value: settings.quickDownloadMode,
                onChanged: (value) => notifier.update(
                  (s) => s.copyWith(quickDownloadMode: value),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        settingsSection(
          context,
          title: l10n.queueSettings,
          children: [
            Text(l10n.concurrentDownloads, style: theme.titleSmall),
            const SizedBox(height: 12),
            ConnectedButtonGroup<int>(
              options: const [(1, '1'), (2, '2'), (3, '3')],
              selected: settings.maxConcurrent.clamp(1, 3),
              onChanged: (value) => notifier.update(
                (settings) => settings.copyWith(maxConcurrent: value),
              ),
            ),
            const SizedBox(height: 16),
            Text(l10n.automaticRetries, style: theme.titleSmall),
            const SizedBox(height: 12),
            ConnectedButtonGroup<int>(
              options: [(0, l10n.retriesOff), (1, '1'), (2, '2'), (3, '3')],
              selected: settings.maxRetries,
              onChanged: (value) => notifier.update(
                (settings) => settings.copyWith(maxRetries: value),
              ),
            ),
            Material(
              color: Colors.transparent,
              child: SwitchListTile(
                title: Text(l10n.retryOnFailure),
                value: settings.autoRetry,
                onChanged: (value) => notifier.update(
                  (settings) => settings.copyWith(autoRetry: value),
                ),
              ),
            ),
            Material(
              color: Colors.transparent,
              child: SwitchListTile(
                title: Text(l10n.completionNotifications),
                value: settings.notifications,
                onChanged: (value) => notifier.update(
                  (settings) => settings.copyWith(notifications: value),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

void _showCardSections(BuildContext context, WidgetRef ref) {
  final l10n = l10nOf(context);
  final settings = ref.read(settingsProvider);
  final sections = settings.behavior.downloadCardSections;
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.downloadCardSections),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in [
              ('title', l10n.downloadTitleField),
              ('author', l10n.downloadAuthorField),
              ('container', l10n.downloadContainer),
              ('adjustAudio', l10n.cardSectionAudio),
              ('adjustVideo', l10n.cardSectionVideo),
              ('templates', l10n.templatesSection),
            ])
              CheckboxListTile(
                dense: true,
                title: Text(entry.$2),
                value: sections.isEmpty || sections.contains(entry.$1),
                onChanged: (value) {
                  final updated = {...sections};
                  if (value ?? false) {
                    updated.add(entry.$1);
                  } else {
                    updated.remove(entry.$1);
                  }
                  ref
                      .read(settingsProvider.notifier)
                      .update(
                        (s) => s.copyWith(
                          behavior: s.behavior.copyWith(
                            downloadCardSections: updated.toList(),
                          ),
                        ),
                      );
                },
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
      ],
    ),
  );
}
