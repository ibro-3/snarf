import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import 'sections/advanced_options.dart';
import 'sections/appearance_options.dart';
import 'sections/downloads_options.dart';
import 'sections/engine_options.dart';
import 'sections/format_options.dart';
import 'sections/network_options.dart';
import 'sections/processing_options.dart';
import 'sections/storage_options.dart';
import 'sections/updating_options.dart';
import 'settings_groups.dart';

/// One settings group, pushed above the shell from the hub.
class SettingsGroupScreen extends ConsumerWidget {
  const SettingsGroupScreen({super.key, required this.group});

  final SettingsGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = l10nOf(context);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(group.label(l10n)),
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final margin = constraints.maxWidth >= AppTokens.wideBreakpoint
              ? AppTokens.wideMargin
              : AppTokens.compactMargin;
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: margin, vertical: 16),
            // My design decision (not in M3): cap the page at a readable
            // width and center it instead of stretching a form across a
            // desktop window.
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppTokens.settingsContentMaxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: switch (group) {
                    SettingsGroup.downloads => const [DownloadsOptions()],
                    SettingsGroup.quality => const [
                      ProcessingOptions(),
                      SizedBox(height: 24),
                      FormatOptions(),
                    ],
                    SettingsGroup.network => const [NetworkOptions()],
                    SettingsGroup.appearance => const [AppearanceOptions()],
                    SettingsGroup.storage => const [StorageOptions()],
                    SettingsGroup.engine => const [
                      EngineOptions(),
                      SizedBox(height: 24),
                      UpdatingOptions(),
                    ],
                    SettingsGroup.advanced => const [AdvancedOptions()],
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
