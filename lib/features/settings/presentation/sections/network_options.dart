import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n.dart';
import '../../application/settings_controller.dart';
import '../../data/app_settings.dart';
import '../option_visibility.dart';
import '../settings_controls.dart';

/// Extracts the selected YouTube player client from a raw extractor-args
/// string so the preset chips stay in sync with manual edits.
String _playerClient(String extractorArgs) {
  final match = RegExp(r'youtube:player_client=([a-z_]+)')
      .firstMatch(extractorArgs);
  final client = match?.group(1) ?? '';
  return const ['web', 'android', 'mweb', 'tv_embedded'].contains(client)
      ? client
      : '';
}

/// Cookies, identity, proxy and connection tuning.
///
/// Options audit: every field below is read outside this directory by
/// `features/download/data/yt_dlp_args.dart` (or the download controller).
/// [NetworkSettings.cookiesFromBrowser] is additionally platform-gated:
/// Android cannot read desktop browser cookie stores, so it is hidden there
/// through [showCookiesFromBrowser].
class NetworkOptions extends ConsumerWidget {
  const NetworkOptions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final l10n = l10nOf(context);
    final network = settings.network;

    return settingsSection(
      context,
      title: l10n.networkSettings,
      onReset: () =>
          notifier.update((s) => s.copyWith(network: const NetworkSettings())),
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.cookie_outlined),
          title: Text(l10n.cookiesTitle),
          subtitle: Text(l10n.cookiesSubtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/cookies'),
        ),
        settingsToggle(
          context,
          title: l10n.useCookiesSetting,
          value: network.useCookies,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(useCookies: v)),
          ),
        ),
        settingsText(
          context,
          label: l10n.cookieProfile,
          value: network.cookiesPath,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(cookiesPath: v)),
          ),
        ),
        // Android has no access to desktop browser cookie stores.
        if (showCookiesFromBrowser(defaultTargetPlatform))
          settingsText(
            context,
            label: l10n.cookiesFromBrowser,
            value: network.cookiesFromBrowser,
            onChanged: (v) => notifier.update(
              (s) => s.copyWith(
                network: s.network.copyWith(cookiesFromBrowser: v),
              ),
            ),
          ),
        settingsText(
          context,
          label: l10n.usernameSetting,
          value: network.username,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(username: v)),
          ),
        ),
        settingsText(
          context,
          label: l10n.passwordSetting,
          value: network.password,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(password: v)),
          ),
        ),
        settingsText(
          context,
          label: l10n.videoPasswordSetting,
          value: network.videoPassword,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(videoPassword: v)),
          ),
        ),
        settingsChoice(
          context,
          label: l10n.youtubePlayerClient,
          helper: l10n.youtubePlayerClientHint,
          value: _playerClient(network.extractorArgs),
          options: const [
            ('', 'Default'),
            ('web', 'Web'),
            ('android', 'Android'),
            ('mweb', 'Mobile web'),
            ('tv_embedded', 'TV embedded'),
          ],
          onChanged: (client) => notifier.update(
            (s) => s.copyWith(
              network: s.network.copyWith(
                extractorArgs: client.isEmpty
                    ? ''
                    : 'youtube:player_client=$client',
              ),
            ),
          ),
        ),
        settingsText(
          context,
          label: l10n.extractorArgsSetting,
          helper: l10n.extractorArgsHint,
          value: network.extractorArgs,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(extractorArgs: v)),
          ),
        ),
        settingsText(
          context,
          label: l10n.proxyUrl,
          value: network.proxy,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(proxy: v)),
          ),
        ),
        settingsText(
          context,
          label: l10n.userAgent,
          value: network.userAgent,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(userAgent: v)),
          ),
        ),
        settingsText(
          context,
          label: l10n.customHeaders,
          helper: l10n.customHeadersHint,
          value: network.headers,
          maxLines: 3,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(headers: v)),
          ),
        ),
        settingsText(
          context,
          label: l10n.limitRate,
          value: network.limitRate,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(limitRate: v)),
          ),
        ),
        settingsText(
          context,
          label: l10n.bufferSize,
          helper: l10n.bufferSizeHint,
          value: network.bufferSize,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(bufferSize: v)),
          ),
        ),
        settingsNumber(
          context,
          label: l10n.socketTimeoutSetting,
          helper: l10n.socketTimeoutHint,
          value: network.socketTimeout,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(socketTimeout: v)),
          ),
        ),
        settingsNumber(
          context,
          label: l10n.concurrentFragmentsSetting,
          helper: l10n.concurrentFragmentsHint,
          value: network.concurrentFragments,
          onChanged: (v) => notifier.update(
            (s) =>
                s.copyWith(network: s.network.copyWith(concurrentFragments: v)),
          ),
        ),
        settingsNumber(
          context,
          label: l10n.sleepIntervalSetting,
          value: network.sleepInterval,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(sleepInterval: v)),
          ),
        ),
        settingsNumber(
          context,
          label: l10n.maxSleepIntervalSetting,
          value: network.maxSleepInterval,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(maxSleepInterval: v)),
          ),
        ),
        settingsNumber(
          context,
          label: l10n.maxDownloadsSetting,
          value: network.maxDownloads,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(maxDownloads: v)),
          ),
        ),
        settingsToggle(
          context,
          title: l10n.forceIpv4Setting,
          value: network.forceIpv4,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(forceIpv4: v)),
          ),
        ),
        settingsToggle(
          context,
          title: l10n.geoBypassSetting,
          value: network.geoBypass,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(geoBypass: v)),
          ),
        ),
        settingsText(
          context,
          label: l10n.matchFiltersSetting,
          helper: l10n.matchFiltersHint,
          value: network.matchFilters,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(matchFilters: v)),
          ),
        ),
        settingsText(
          context,
          label: l10n.playlistItemsSetting,
          helper: l10n.playlistItemsHint,
          value: network.playlistItems,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(network: s.network.copyWith(playlistItems: v)),
          ),
        ),
      ],
    );
  }
}
