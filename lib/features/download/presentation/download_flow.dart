import '../../../l10n/app_localizations.dart';
import '../../settings/data/app_settings.dart';
import '../data/video_info.dart';

/// Whether a download should open the options card before starting.
///
/// Casual default: one tap starts the download with the best quality; the
/// card is opt-in from Settings or forced by the "Download options" button.
bool shouldShowDownloadCard(AppSettings settings, {bool forceCard = false}) =>
    forceCard || settings.behavior.showDownloadCard;

/// Best-quality video preset, used when the user has not picked a format.
FormatOption defaultVideoFormat(AppLocalizations l10n) => FormatOption(
  id: 'bestvideo+bestaudio/best',
  label: l10n.formatBestQuality,
  extension: 'mp4',
  tier: 'best',
);

/// Best audio preset, used for audio-only downloads.
FormatOption defaultAudioFormat(AppLocalizations l10n) => FormatOption(
  id: 'bestaudio/best',
  label: l10n.formatAudio,
  extension: 'm4a',
  tier: 'audio',
  hasVideo: false,
  hasAudio: true,
);
