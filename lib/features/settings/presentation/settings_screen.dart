import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import 'settings_groups.dart';

/// Settings hub: seven group pages instead of one all-options wall.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppBar(
          automaticallyImplyLeading: false,
          // The rail is the way back on wide windows; on compact ones the
          // AppBar carries an explicit back arrow to the Download branch.
          leading: MediaQuery.sizeOf(context).width < AppTokens.wideBreakpoint
              ? IconButton(
                  tooltip: l10n.download,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => context.go('/download'),
                )
              : null,
          title: Text(l10n.settings),
          backgroundColor: scheme.surface,
          surfaceTintColor: Colors.transparent,
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final margin = constraints.maxWidth >= AppTokens.wideBreakpoint
                  ? AppTokens.wideMargin
                  : AppTokens.compactMargin;
              return ListView.separated(
                // The hub is one M3 list section: 24dp above and below it,
                // with outline-variant dividers between the tiles.
                padding: EdgeInsets.fromLTRB(margin, 24, margin, 24),
                itemCount: SettingsGroup.values.length,
                separatorBuilder: (_, _) =>
                    Divider(color: scheme.outlineVariant, height: 1),
                itemBuilder: (context, index) {
                  final group = SettingsGroup.values[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    // M3 (components/lists.md): a 40dp leading icon container
                    // on secondaryContainer. Optical roundness (tokens.md):
                    // inner = outer - padding, so 8dp padding inside a 12dp
                    // square leaves 4dp for any nested shape (the icon itself
                    // is not a shape).
                    leading: Container(
                      width: 40,
                      height: 40,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      ),
                      child: Icon(
                        group.icon,
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                    title: Text(group.label(l10n), style: theme.titleMedium),
                    subtitle: Text(
                      group.description(l10n),
                      style: theme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/settings/group/${group.name}'),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
