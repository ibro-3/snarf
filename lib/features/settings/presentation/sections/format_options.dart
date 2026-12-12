import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n.dart';
import '../../application/settings_controller.dart';
import '../../data/app_settings.dart';
import '../settings_controls.dart';

/// Format picking order and filtering.
class FormatOptions extends ConsumerWidget {
  const FormatOptions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final l10n = l10nOf(context);
    final format = settings.format;

    return settingsSection(
      context,
      title: l10n.formatSettings,
      onReset: () =>
          notifier.update((s) => s.copyWith(format: const FormatSettings())),
      children: [
        settingsChoice(
          context,
          label: l10n.formatOrder,
          value: format.formatOrder,
          options: const [
            ('size', 'Size'),
            ('container', 'Container'),
            ('codec', 'Codec'),
            ('id', 'ID'),
          ],
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(format: s.format.copyWith(formatOrder: v)),
          ),
        ),
        settingsChoice(
          context,
          label: l10n.formatFilter,
          value: format.formatFilter,
          options: [
            ('all', l10n.allFormats),
            ('suggested', l10n.formatFilterSuggested),
            ('smallestPerResolution', l10n.formatFilterSmallest),
          ],
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(format: s.format.copyWith(formatFilter: v)),
          ),
        ),
        settingsToggle(
          context,
          title: l10n.updateFormatsOnOpen,
          value: format.updateFormatsOnOpen,
          onChanged: (v) => notifier.update(
            (s) =>
                s.copyWith(format: s.format.copyWith(updateFormatsOnOpen: v)),
          ),
        ),
      ],
    );
  }
}
