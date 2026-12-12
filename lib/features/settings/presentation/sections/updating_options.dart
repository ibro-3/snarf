import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/fdroid.dart';
import '../../../../core/l10n.dart';
import '../../application/settings_controller.dart';
import '../../data/app_settings.dart';
import '../settings_controls.dart';

/// yt-dlp update channel, custom channels and auto-update behavior.
class UpdatingOptions extends ConsumerWidget {
  const UpdatingOptions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final l10n = l10nOf(context);
    final updating = settings.updating;

    return settingsSection(
      context,
      title: l10n.updatingSettings,
      onReset: () => notifier.update(
        (s) => s.copyWith(updating: const UpdatingSettings()),
      ),
      children: [
        settingsChoice(
          context,
          label: l10n.updateChannel,
          value: updating.updateChannel,
          options: [
            ('stable', l10n.channelStable),
            ('nightly', l10n.channelNightly),
            ('master', l10n.channelMaster),
            for (final custom in updating.customChannels)
              (custom.name, custom.name),
          ],
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(updating: s.updating.copyWith(updateChannel: v)),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.add_link),
          title: Text(l10n.customChannels),
          subtitle: Text(l10n.customChannelHint),
          trailing: IconButton(
            icon: const Icon(Icons.add),
            tooltip: l10n.addChannel,
            onPressed: () => _showChannelEditor(context, ref),
          ),
        ),
        for (final custom in updating.customChannels)
          ListTile(
            dense: true,
            title: Text(custom.name),
            subtitle: Text(custom.repo),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.check_circle_outline),
                  tooltip: l10n.channelStable,
                  onPressed: () => notifier.update(
                    (s) => s.copyWith(
                      updating: s.updating.copyWith(updateChannel: custom.name),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: l10n.deleteChannel,
                  onPressed: () => notifier.update(
                    (s) => s.copyWith(
                      updating: s.updating.copyWith(
                        customChannels: s.updating.customChannels
                            .where((c) => c.name != custom.name)
                            .toList(),
                        updateChannel: s.updating.updateChannel == custom.name
                            ? 'stable'
                            : s.updating.updateChannel,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (!kFdroid) ...[
          settingsToggle(
            context,
            title: l10n.autoUpdate,
            value: updating.autoUpdate,
            onChanged: (v) => notifier.update(
              (s) => s.copyWith(updating: s.updating.copyWith(autoUpdate: v)),
            ),
          ),
          settingsToggle(
            context,
            title: l10n.updateWhileDownloading,
            value: updating.updateWhileDownloading,
            onChanged: (v) => notifier.update(
              (s) => s.copyWith(
                updating: s.updating.copyWith(updateWhileDownloading: v),
              ),
            ),
          ),
        ],
        settingsToggle(
          context,
          title: l10n.includePrerelease,
          value: updating.includePrerelease,
          onChanged: (v) => notifier.update(
            (s) =>
                s.copyWith(updating: s.updating.copyWith(includePrerelease: v)),
          ),
        ),
      ],
    );
  }
}

Future<void> _showChannelEditor(BuildContext context, WidgetRef ref) async {
  final l10n = l10nOf(context);
  final name = TextEditingController();
  final repo = TextEditingController();
  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.addChannel),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            decoration: InputDecoration(
              labelText: l10n.channelName,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: repo,
            decoration: InputDecoration(
              labelText: l10n.channelRepo,
              hintText: 'owner/repository',
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.save),
        ),
      ],
    ),
  );
  if (saved != true || !context.mounted) return;
  final channelName = name.text.trim();
  final channelRepo = repo.text.trim();
  if (channelName.isEmpty || channelRepo.isEmpty) return;
  await ref
      .read(settingsProvider.notifier)
      .update(
        (s) => s.copyWith(
          updating: s.updating.copyWith(
            customChannels: [
              ...s.updating.customChannels.where((c) => c.name != channelName),
              UpdateChannel(name: channelName, repo: channelRepo),
            ],
          ),
        ),
      );
}
