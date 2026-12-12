import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n.dart';
import '../../../../shared/connected_button_group.dart';
import '../../application/settings_controller.dart';
import '../settings_controls.dart';

/// Theme, language, contrast, rail and the navigation order editor.
class AppearanceOptions extends ConsumerWidget {
  const AppearanceOptions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final l10n = l10nOf(context);
    final theme = Theme.of(context).textTheme;

    return settingsSection(
      context,
      title: l10n.appearance,
      children: [
        Text(l10n.theme, style: theme.titleSmall),
        const SizedBox(height: 12),
        ConnectedButtonGroup<String>(
          options: [
            ('system', l10n.system),
            ('light', l10n.light),
            ('dark', l10n.dark),
          ],
          selected: settings.themeMode,
          onChanged: (value) =>
              ref.read(settingsProvider.notifier).setThemeMode(value),
        ),
        const SizedBox(height: 16),
        Text(l10n.language, style: theme.titleSmall),
        const SizedBox(height: 12),
        ConnectedButtonGroup<String>(
          options: [
            ('system', l10n.system),
            ('en', 'English'),
            ('es', 'Español'),
          ],
          selected: settings.locale,
          onChanged: (value) =>
              ref.read(settingsProvider.notifier).setLocale(value),
        ),
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            title: Text(l10n.dynamicColor),
            subtitle: Text(l10n.dynamicColorSubtitle),
            value: settings.dynamicColor,
            onChanged: (value) =>
                ref.read(settingsProvider.notifier).setDynamicColor(value),
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.contrastLevel, style: theme.titleSmall),
        const SizedBox(height: 12),
        ConnectedButtonGroup<String>(
          options: [
            ('standard', l10n.contrastStandard),
            ('medium', l10n.contrastMedium),
            ('high', l10n.contrastHigh),
          ],
          selected: settings.contrastLevel,
          onChanged: (value) =>
              ref.read(settingsProvider.notifier).setContrastLevel(value),
        ),
        const SizedBox(height: 8),
        Text(l10n.railModeSetting, style: theme.titleSmall),
        const SizedBox(height: 12),
        ConnectedButtonGroup<String>(
          options: [
            ('auto', l10n.railModeAuto),
            ('collapsed', l10n.railModeCollapsed),
            ('expanded', l10n.railModeExpanded),
          ],
          selected: settings.railMode,
          onChanged: (value) =>
              ref.read(settingsProvider.notifier).setRailMode(value),
        ),
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            title: Text(l10n.sideSheetPickerSetting),
            value: settings.sideSheetFormatPicker,
            onChanged: (value) => ref
                .read(settingsProvider.notifier)
                .setSideSheetFormatPicker(value),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: settings.supportingPaneWidth == null
                ? null
                : () => ref
                      .read(settingsProvider.notifier)
                      .setSupportingPaneWidth(null),
            icon: const Icon(Icons.format_clear),
            label: Text(l10n.resetPaneWidth),
          ),
        ),
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            title: Text(l10n.incognitoMode),
            subtitle: Text(l10n.incognitoModeSubtitle),
            secondary: Icon(
              settings.incognitoMode ? Icons.visibility_off : Icons.visibility,
            ),
            value: settings.incognitoMode,
            onChanged: (value) => ref
                .read(settingsProvider.notifier)
                .update((s) => s.copyWith(incognitoMode: value)),
          ),
        ),
        const SizedBox(height: 8),
        const _NavOrderEditor(),
      ],
    );
  }
}

/// Navigation order editor with drag-to-reorder and visibility toggles.
/// "My design decision (not in M3)": hiding a destination removes it from
/// the persisted order list rather than storing a separate flag.
class _NavOrderEditor extends ConsumerWidget {
  const _NavOrderEditor();

  static const _destinations = [
    ('download', Icons.download_outlined),
    ('library', Icons.video_library_outlined),
    ('settings', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final l10n = l10nOf(context);
    final order = settings.navOrder.isEmpty
        ? _destinations.map((d) => d.$1).toList()
        : [...settings.navOrder];
    for (final dest in _destinations) {
      if (!order.contains(dest.$1)) order.add(dest.$1);
    }

    String labelFor(String key) => switch (key) {
      'download' => l10n.download,
      'library' => l10n.library,
      _ => l10n.settings,
    };
    IconData iconFor(String key) => _destinations
        .firstWhere(
          (d) => d.$1 == key,
          orElse: () => ('settings', Icons.settings_outlined),
        )
        .$2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.navOrder, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(
          l10n.navOrderSubtitle,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: order.length,
          onReorderItem: (oldIndex, newIndex) {
            final updated = [...order];
            final item = updated.removeAt(oldIndex);
            updated.insert(newIndex, item);
            ref
                .read(settingsProvider.notifier)
                .update((s) => s.copyWith(navOrder: updated));
          },
          itemBuilder: (context, index) {
            final key = order[index];
            final visible =
                settings.navOrder.isEmpty || settings.navOrder.contains(key);
            return ListTile(
              key: ValueKey(key),
              leading: Icon(iconFor(key)),
              title: Text(labelFor(key)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: visible,
                    onChanged: (value) {
                      final updated = [...order];
                      if (value) {
                        if (!updated.contains(key)) updated.add(key);
                      } else {
                        updated.remove(key);
                      }
                      ref
                          .read(settingsProvider.notifier)
                          .update((s) => s.copyWith(navOrder: updated));
                    },
                  ),
                  const Icon(Icons.drag_handle, size: 20),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
