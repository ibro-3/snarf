import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';

/// The seven settings areas behind the hub.
///
/// Each group is its own page so a single option wall never has to hold every
/// power feature at once. Names are stable route segments (`:group`).
enum SettingsGroup {
  downloads,
  quality,
  network,
  appearance,
  storage,
  engine,
  advanced,
}

extension SettingsGroupX on SettingsGroup {
  String label(AppLocalizations l10n) => switch (this) {
    SettingsGroup.downloads => l10n.downloadSettings,
    SettingsGroup.quality => l10n.groupQuality,
    SettingsGroup.network => l10n.groupNetwork,
    SettingsGroup.appearance => l10n.appearance,
    SettingsGroup.storage => l10n.groupStorage,
    SettingsGroup.engine => l10n.groupEngine,
    SettingsGroup.advanced => l10n.groupAdvanced,
  };

  String description(AppLocalizations l10n) => switch (this) {
    SettingsGroup.downloads => l10n.groupDownloadsDescription,
    SettingsGroup.quality => l10n.groupQualityDescription,
    SettingsGroup.network => l10n.groupNetworkDescription,
    SettingsGroup.appearance => l10n.groupAppearanceDescription,
    SettingsGroup.storage => l10n.groupStorageDescription,
    SettingsGroup.engine => l10n.groupEngineDescription,
    SettingsGroup.advanced => l10n.groupAdvancedDescription,
  };

  IconData get icon => switch (this) {
    SettingsGroup.downloads => Icons.download_outlined,
    SettingsGroup.quality => Icons.high_quality_outlined,
    SettingsGroup.network => Icons.lan_outlined,
    SettingsGroup.appearance => Icons.palette_outlined,
    SettingsGroup.storage => Icons.storage_outlined,
    SettingsGroup.engine => Icons.terminal,
    SettingsGroup.advanced => Icons.tune,
  };
}
