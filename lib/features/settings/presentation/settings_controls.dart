import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/connected_button_group.dart';

/// A settings card: emphasized group title, optional reset action, children.
///
/// Styling is carried over from the old all-options page so the split pages
/// look identical to the wall they replace.
Widget settingsSection(
  BuildContext context, {
  required String title,
  VoidCallback? onReset,
  required List<Widget> children,
}) {
  final scheme = Theme.of(context).colorScheme;
  final l10n = l10nOf(context);
  return Material(
    color: scheme.surfaceContainerLow,
    borderRadius: BorderRadius.circular(AppTokens.cardRadius),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.all(AppTokens.radiusLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                title,
                style: AppType.titleMediumEmphasized.copyWith(
                  color: scheme.primary,
                ),
              ),
              const Spacer(),
              if (onReset != null)
                TextButton(onPressed: onReset, child: Text(l10n.resetSection)),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );
}

/// A labelled switch row. [description] becomes the supporting line.
Widget settingsToggle(
  BuildContext context, {
  required String title,
  String? description,
  required bool value,
  required ValueChanged<bool> onChanged,
}) => Material(
  color: Colors.transparent,
  child: SwitchListTile(
    dense: true,
    title: Text(title),
    subtitle: description == null ? null : Text(description),
    value: value,
    onChanged: onChanged,
  ),
);

/// A single-select choice rendered as a connected button group.
///
/// [helper] is an optional one-line explanation under the group.
Widget settingsChoice(
  BuildContext context, {
  required String label,
  required String value,
  required List<(String, String)> options,
  required ValueChanged<String> onChanged,
  String? helper,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 8),
      ConnectedButtonGroup<String>(
        options: options,
        selected: value,
        onChanged: onChanged,
      ),
      if (helper != null) ...[
        const SizedBox(height: 4),
        Text(
          helper,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    ],
  ),
);

/// A text option field. [helper] is the supporting line under the field.
Widget settingsText(
  BuildContext context, {
  required String label,
  required String value,
  required ValueChanged<String> onChanged,
  String? helper,
  int maxLines = 1,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: TextField(
    controller: TextEditingController(text: value),
    maxLines: maxLines,
    decoration: InputDecoration(
      labelText: label,
      helperText: helper,
      border: const OutlineInputBorder(),
      isDense: true,
    ),
    onChanged: onChanged,
  ),
);

/// A numeric option field; an empty field maps to zero.
Widget settingsNumber(
  BuildContext context, {
  required String label,
  required int value,
  required ValueChanged<int> onChanged,
  String? helper,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: TextField(
    controller: TextEditingController(text: value == 0 ? '' : '$value'),
    keyboardType: TextInputType.number,
    decoration: InputDecoration(
      labelText: label,
      helperText: helper,
      border: const OutlineInputBorder(),
      isDense: true,
    ),
    onChanged: (v) => onChanged(int.tryParse(v) ?? 0),
  ),
);
