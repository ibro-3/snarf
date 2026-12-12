import '../../../l10n/app_localizations.dart';

/// Categories of yt-dlp failures that get friendly, actionable copy.
enum DownloadErrorKind {
  network,
  unavailable,
  unsupportedSite,
  diskSpace,
  cookies,
  unknown,
}

/// Maps a raw yt-dlp error string to a [DownloadErrorKind].
///
/// Matching is case-insensitive and ordered from the most specific signal to
/// the most generic, so e.g. a disk-full message that also mentions the
/// network is still reported as [DownloadErrorKind.diskSpace].
DownloadErrorKind classifyDownloadError(String raw) {
  final text = raw.toLowerCase();
  bool containsAny(List<String> needles) =>
      needles.any((needle) => text.contains(needle));

  if (containsAny(['no space left on device', 'errno 28'])) {
    return DownloadErrorKind.diskSpace;
  }
  if (containsAny(['sign in to confirm', '--cookies', 'cookies'])) {
    return DownloadErrorKind.cookies;
  }
  if (containsAny([
    'getaddrinfo',
    'unable to download webpage',
    'network is unreachable',
    'temporary failure in name resolution',
    'connection reset',
  ])) {
    return DownloadErrorKind.network;
  }
  if (containsAny([
    'video unavailable',
    'private video',
    'members-only',
    'has been removed',
    'this video is not available',
  ])) {
    return DownloadErrorKind.unavailable;
  }
  if (containsAny(['unsupported url', 'no video formats found'])) {
    return DownloadErrorKind.unsupportedSite;
  }
  return DownloadErrorKind.unknown;
}

/// Short, human title for a failure category.
String downloadErrorTitle(DownloadErrorKind kind, AppLocalizations l10n) =>
    switch (kind) {
      DownloadErrorKind.network => l10n.errorNetworkTitle,
      DownloadErrorKind.unavailable => l10n.errorUnavailableTitle,
      DownloadErrorKind.unsupportedSite => l10n.errorUnsupportedTitle,
      DownloadErrorKind.diskSpace => l10n.errorDiskTitle,
      DownloadErrorKind.cookies => l10n.errorCookiesTitle,
      DownloadErrorKind.unknown => l10n.errorUnknownTitle,
    };

/// One-sentence next step for a failure category.
String downloadErrorBody(DownloadErrorKind kind, AppLocalizations l10n) =>
    switch (kind) {
      DownloadErrorKind.network => l10n.errorNetworkBody,
      DownloadErrorKind.unavailable => l10n.errorUnavailableBody,
      DownloadErrorKind.unsupportedSite => l10n.errorUnsupportedBody,
      DownloadErrorKind.diskSpace => l10n.errorDiskBody,
      DownloadErrorKind.cookies => l10n.errorCookiesBody,
      DownloadErrorKind.unknown => l10n.errorUnknownBody,
    };
