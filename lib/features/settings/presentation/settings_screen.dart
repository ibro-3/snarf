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
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.compactMargin,
              vertical: 8,
            ),
            itemCount: SettingsGroup.values.length,
            separatorBuilder: (_, _) =>
                Divider(color: scheme.outlineVariant, height: 1),
            itemBuilder: (context, index) {
              final group = SettingsGroup.values[index];
              return ListTile(
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  ),
                  child: Icon(group.icon, color: scheme.onSecondaryContainer),
                ),
                title: Text(group.label(l10n)),
                subtitle: Text(group.description(l10n)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/settings/group/${group.name}'),
              );
            },
          ),
        ),
      ],
    );
  }
}
