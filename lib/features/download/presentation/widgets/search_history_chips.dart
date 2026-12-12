import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n.dart';

/// Recent links shown as tappable chips above the URL field.
class SearchHistoryChips extends StatelessWidget {
  const SearchHistoryChips({
    super.key,
    required this.items,
    required this.onSelected,
    required this.onClear,
    this.maxVisible = 5,
  });

  final List<String> items;
  final ValueChanged<String> onSelected;
  final VoidCallback onClear;
  final int maxVisible;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = l10nOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(l10n.searchHistory, style: theme.textTheme.titleSmall),
            const Spacer(),
            IconButton(
              tooltip: l10n.clearHistory,
              icon: const Icon(Icons.clear_all),
              onPressed: onClear,
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final item in items.take(maxVisible.clamp(0, items.length)))
              ActionChip(
                onPressed: () => onSelected(item),
                label: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: Text(
                    item,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
