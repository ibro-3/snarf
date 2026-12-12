import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/confirm.dart';
import '../../../download/presentation/widgets/welcome_sheet.dart';
import '../../application/settings_controller.dart';
import '../../data/app_settings.dart';
import '../settings_controls.dart';

/// Power features: command templates, filename template, search preferences
/// and the tool shortcuts that used to live on the all-options wall.
class AdvancedOptions extends ConsumerWidget {
  const AdvancedOptions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final l10n = l10nOf(context);
    final behavior = settings.behavior;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        settingsSection(
          context,
          title: l10n.commandTemplates,
          children: const [_CommandTemplatesSection()],
        ),
        const SizedBox(height: 24),
        settingsSection(
          context,
          title: l10n.filenameTemplate,
          children: const [_FilenameTemplateField()],
        ),
        const SizedBox(height: 24),
        settingsSection(
          context,
          title: l10n.searchPreferences,
          children: [
            settingsChoice(
              context,
              label: l10n.preferredSearchEngine,
              value: behavior.preferredSearchEngine,
              options: const [
                ('youtube', 'YouTube'),
                ('youtubeMusic', 'YouTube Music'),
                ('soundcloud', 'SoundCloud'),
                ('bilibili', 'Bilibili'),
              ],
              onChanged: (v) => notifier.update(
                (s) => s.copyWith(
                  behavior: s.behavior.copyWith(preferredSearchEngine: v),
                ),
              ),
            ),
            settingsNumber(
              context,
              label: l10n.searchCount,
              value: behavior.searchCount,
              onChanged: (v) => notifier.update(
                (s) => s.copyWith(
                  behavior: s.behavior.copyWith(searchCount: v.clamp(1, 50)),
                ),
              ),
            ),
            settingsToggle(
              context,
              title: l10n.hideThumbnails,
              value: behavior.hideThumbnails,
              onChanged: (v) => notifier.update(
                (s) => s.copyWith(
                  behavior: s.behavior.copyWith(hideThumbnails: v),
                ),
              ),
            ),
            settingsToggle(
              context,
              title: l10n.checkClipboardSetting,
              value: behavior.checkClipboard,
              onChanged: (v) => notifier.update(
                (s) => s.copyWith(
                  behavior: s.behavior.copyWith(checkClipboard: v),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        settingsSection(
          context,
          title: l10n.shortcuts,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.terminal),
              title: Text(l10n.terminalTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/terminal'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.auto_mode),
              title: Text(l10n.sourcesTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/observe-sources'),
            ),
            Material(
              color: Colors.transparent,
              child: ListTile(
                leading: const Icon(Icons.waving_hand_outlined),
                title: Text(l10n.replayWelcome),
                onTap: () => showWelcomeSheet(context, onDone: () {}),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Filename template field with live preview card.
class _FilenameTemplateField extends ConsumerWidget {
  const _FilenameTemplateField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    final l10n = l10nOf(context);
    final controller = TextEditingController(text: settings.filenameTemplate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: l10n.filenameTemplate,
            hintText: l10n.filenameTemplateHint,
            prefixIcon: const Icon(Icons.text_fields),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            ),
          ),
          onSubmitted: (value) => ref
              .read(settingsProvider.notifier)
              .update((s) => s.copyWith(filenameTemplate: value)),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          child: Row(
            children: [
              const Icon(Icons.description_outlined, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  controller.text.isNotEmpty
                      ? controller.text
                      : l10n.filenameTemplateHint,
                  style: theme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Saved yt-dlp argument templates with import/export.
class _CommandTemplatesSection extends ConsumerWidget {
  const _CommandTemplatesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    final l10n = l10nOf(context);
    final templates = settings.commandTemplates;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.copy_all_outlined),
              tooltip: l10n.exportTemplates,
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(
                    text: jsonEncode(templates.map((t) => t.toJson()).toList()),
                  ),
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.templatesExported)),
                  );
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.download_outlined),
              tooltip: l10n.importTemplates,
              onPressed: () async {
                final data = await Clipboard.getData(Clipboard.kTextPlain);
                if (!context.mounted) return;
                try {
                  final decoded = jsonDecode(data?.text ?? '');
                  if (decoded is! List) throw const FormatException();
                  final incoming = decoded
                      .whereType<Map<String, Object?>>()
                      .map(CommandTemplate.fromJson)
                      .toList();
                  if (incoming.isEmpty) throw const FormatException();
                  final merged = [...templates];
                  for (final template in incoming) {
                    final index = merged.indexWhere((t) => t.id == template.id);
                    if (index >= 0) {
                      merged[index] = template;
                    } else {
                      merged.add(template);
                    }
                  }
                  await ref
                      .read(settingsProvider.notifier)
                      .update((s) => s.copyWith(commandTemplates: merged));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.templatesImported)),
                    );
                  }
                } on Object {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.templatesImportInvalid)),
                    );
                  }
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: l10n.newTemplate,
              onPressed: () => _showTemplateEditor(context, ref),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          l10n.commandTemplatesSubtitle,
          style: theme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        if (templates.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            ),
            child: Text(
              l10n.noTemplates,
              style: theme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: templates.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final template = templates[index];
              return ListTile(
                key: ValueKey(template.id),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                ),
                tileColor: scheme.surfaceContainerHigh,
                leading: CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: Text(
                    template.label.isNotEmpty ? template.label[0] : '?',
                  ),
                ),
                title: Text(template.label, style: theme.titleMedium),
                subtitle: Text(
                  template.args,
                  style: theme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontFamily: 'monospace',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: l10n.editTemplate,
                      onPressed: () =>
                          _showTemplateEditor(context, ref, template: template),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: l10n.deleteTemplate,
                      onPressed: () async {
                        final confirmed = await showConfirmDialog(
                          context,
                          title: l10n.deleteTemplate,
                          message: l10n.confirmDelete,
                          confirmLabel: l10n.delete,
                          cancelLabel: l10n.cancel,
                          destructive: true,
                        );
                        if (confirmed) _deleteTemplate(ref, template.id);
                      },
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  void _showTemplateEditor(
    BuildContext context,
    WidgetRef ref, {
    CommandTemplate? template,
  }) {
    final l10n = l10nOf(context);
    final isEditing = template != null;
    final labelController = TextEditingController(text: template?.label ?? '');
    final argsController = TextEditingController(text: template?.args ?? '');
    final scheme = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.bottomSheetRadius),
        ),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: AppTokens.sheetMaxWidth,
            maxHeight: MediaQuery.sizeOf(context).height * 0.8,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isEditing ? l10n.editTemplate : l10n.newTemplate,
                  style: AppType.titleLargeEmphasized.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: labelController,
                  decoration: InputDecoration(
                    labelText: l10n.templateLabel,
                    prefixIcon: const Icon(Icons.label_outline),
                    border: OutlineInputBorder(
                      borderRadius: AppTokens.radiusFull,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: argsController,
                  maxLines: 6,
                  decoration: InputDecoration(
                    labelText: l10n.templateArgs,
                    hintText: l10n.templateArgsHint,
                    prefixIcon: const Icon(Icons.terminal),
                    filled: true,
                    fillColor: scheme.surfaceContainerHighest,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      borderSide: BorderSide.none,
                    ),
                    alignLabelWithHint: true,
                  ),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 14,
                    height: 20 / 14,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.cancel),
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () {
                        final label = labelController.text.trim();
                        final args = argsController.text.trim();
                        if (label.isEmpty) return;
                        final now = DateTime.now().millisecondsSinceEpoch;
                        final settings = ref.read(settingsProvider);
                        final updatedTemplates = [...settings.commandTemplates];
                        if (isEditing) {
                          final idx = updatedTemplates.indexWhere(
                            (t) => t.id == template.id,
                          );
                          if (idx >= 0) {
                            updatedTemplates[idx] = updatedTemplates[idx]
                                .copyWith(
                                  label: label,
                                  args: args,
                                  updatedAt: now,
                                );
                          }
                        } else {
                          updatedTemplates.add(
                            CommandTemplate(
                              id: now.toString(),
                              label: label,
                              args: args,
                              createdAt: now,
                              updatedAt: now,
                            ),
                          );
                        }
                        ref
                            .read(settingsProvider.notifier)
                            .update(
                              (s) => s.copyWith(
                                commandTemplates: updatedTemplates,
                              ),
                            );
                        Navigator.of(context).pop();
                      },
                      child: Text(l10n.save),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _deleteTemplate(WidgetRef ref, String templateId) {
    final settings = ref.read(settingsProvider);
    final updated = settings.commandTemplates
        .where((t) => t.id != templateId)
        .toList();
    ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(commandTemplates: updated));
  }
}
