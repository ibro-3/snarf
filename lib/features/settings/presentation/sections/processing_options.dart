import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n.dart';
import '../../application/settings_controller.dart';
import '../../data/app_settings.dart';
import '../settings_controls.dart';

/// Post-download processing: metadata, subtitles, thumbnails and output format.
class ProcessingOptions extends ConsumerWidget {
  const ProcessingOptions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final l10n = l10nOf(context);
    final processing = settings.processing;

    return settingsSection(
      context,
      title: l10n.processingSettings,
      onReset: () => notifier.update(
        (s) => s.copyWith(processing: const ProcessingSettings()),
      ),
      children: [
        for (final entry in <(String, bool, ValueChanged<bool>)>[
          (
            l10n.embedMetadataOption,
            processing.embedMetadata,
            (v) => notifier.update(
              (s) => s.copyWith(
                processing: s.processing.copyWith(embedMetadata: v),
              ),
            ),
          ),
          (
            l10n.writeDescriptionSetting,
            processing.writeDescription,
            (v) => notifier.update(
              (s) => s.copyWith(
                processing: s.processing.copyWith(writeDescription: v),
              ),
            ),
          ),
          (
            l10n.writeInfoJsonSetting,
            processing.writeInfoJson,
            (v) => notifier.update(
              (s) => s.copyWith(
                processing: s.processing.copyWith(writeInfoJson: v),
              ),
            ),
          ),
          (
            l10n.splitChaptersSetting,
            processing.splitChapters,
            (v) => notifier.update(
              (s) => s.copyWith(
                processing: s.processing.copyWith(splitChapters: v),
              ),
            ),
          ),
          (
            l10n.mtimeSetting,
            processing.mtime,
            (v) => notifier.update(
              (s) => s.copyWith(processing: s.processing.copyWith(mtime: v)),
            ),
          ),
          (
            l10n.embedSubsOption,
            processing.embedSubs,
            (v) => notifier.update(
              (s) =>
                  s.copyWith(processing: s.processing.copyWith(embedSubs: v)),
            ),
          ),
          (
            l10n.writeSubsOption,
            processing.writeSubs,
            (v) => notifier.update(
              (s) =>
                  s.copyWith(processing: s.processing.copyWith(writeSubs: v)),
            ),
          ),
          (
            l10n.writeAutoSubsSetting,
            processing.writeAutoSubs,
            (v) => notifier.update(
              (s) => s.copyWith(
                processing: s.processing.copyWith(writeAutoSubs: v),
              ),
            ),
          ),
          (
            l10n.embedThumbnailOption,
            processing.embedThumbnail,
            (v) => notifier.update(
              (s) => s.copyWith(
                processing: s.processing.copyWith(embedThumbnail: v),
              ),
            ),
          ),
          (
            l10n.writeThumbnailSetting,
            processing.writeThumbnail,
            (v) => notifier.update(
              (s) => s.copyWith(
                processing: s.processing.copyWith(writeThumbnail: v),
              ),
            ),
          ),
          (
            l10n.addChaptersOption,
            processing.addChapters,
            (v) => notifier.update(
              (s) =>
                  s.copyWith(processing: s.processing.copyWith(addChapters: v)),
            ),
          ),
          (
            l10n.forceKeyframesSetting,
            processing.forceKeyframesAtCuts,
            (v) => notifier.update(
              (s) => s.copyWith(
                processing: s.processing.copyWith(forceKeyframesAtCuts: v),
              ),
            ),
          ),
          (
            l10n.liveFromStartSetting,
            processing.liveFromStart,
            (v) => notifier.update(
              (s) => s.copyWith(
                processing: s.processing.copyWith(liveFromStart: v),
              ),
            ),
          ),
          (
            l10n.waitForVideoSetting,
            processing.waitForVideo,
            (v) => notifier.update(
              (s) => s.copyWith(
                processing: s.processing.copyWith(waitForVideo: v),
              ),
            ),
          ),
          (
            l10n.sponsorBlockOption,
            processing.sponsorBlock,
            (v) => notifier.update(
              (s) => s.copyWith(
                processing: s.processing.copyWith(sponsorBlock: v),
              ),
            ),
          ),
          (
            l10n.remuxOnlySetting,
            processing.remuxOnly,
            (v) => notifier.update(
              (s) =>
                  s.copyWith(processing: s.processing.copyWith(remuxOnly: v)),
            ),
          ),
          (
            l10n.alsoAudioSetting,
            processing.alsoDownloadAudio,
            (v) => notifier.update(
              (s) => s.copyWith(
                processing: s.processing.copyWith(alsoDownloadAudio: v),
              ),
            ),
          ),
        ])
          settingsToggle(
            context,
            title: entry.$1,
            value: entry.$2,
            onChanged: entry.$3,
          ),
        settingsText(
          context,
          label: l10n.subLanguages,
          value: processing.subLangs,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(processing: s.processing.copyWith(subLangs: v)),
          ),
        ),
        settingsText(
          context,
          label: l10n.subtitleFormat,
          value: processing.subFormat,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(processing: s.processing.copyWith(subFormat: v)),
          ),
        ),
        settingsText(
          context,
          label: l10n.thumbnailFormatSetting,
          value: processing.thumbnailFormat,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(
              processing: s.processing.copyWith(thumbnailFormat: v),
            ),
          ),
        ),
        settingsText(
          context,
          label: l10n.sponsorBlockCategories,
          value: processing.sponsorBlockCategories,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(
              processing: s.processing.copyWith(sponsorBlockCategories: v),
            ),
          ),
        ),
        settingsText(
          context,
          label: l10n.sponsorBlockApi,
          value: processing.sponsorBlockApi,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(
              processing: s.processing.copyWith(sponsorBlockApi: v),
            ),
          ),
        ),
        settingsText(
          context,
          label: l10n.downloadSections,
          value: processing.downloadSections,
          maxLines: 3,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(
              processing: s.processing.copyWith(downloadSections: v),
            ),
          ),
        ),
        settingsText(
          context,
          label: l10n.cropSetting,
          value: processing.crop,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(processing: s.processing.copyWith(crop: v)),
          ),
        ),
        settingsNumber(
          context,
          label: l10n.waitForVideoMin,
          value: processing.waitForVideoMinutes,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(
              processing: s.processing.copyWith(waitForVideoMinutes: v),
            ),
          ),
        ),
        settingsNumber(
          context,
          label: l10n.waitForVideoMax,
          value: processing.waitForVideoMaxMinutes,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(
              processing: s.processing.copyWith(waitForVideoMaxMinutes: v),
            ),
          ),
        ),
        settingsText(
          context,
          label: l10n.audioFormatSetting,
          value: processing.audioFormat,
          onChanged: (v) => notifier.update(
            (s) =>
                s.copyWith(processing: s.processing.copyWith(audioFormat: v)),
          ),
        ),
        settingsNumber(
          context,
          label: l10n.audioBitrateSetting,
          value: processing.audioBitrate,
          onChanged: (v) => notifier.update(
            (s) =>
                s.copyWith(processing: s.processing.copyWith(audioBitrate: v)),
          ),
        ),
        settingsText(
          context,
          label: l10n.videoFormatSetting,
          value: processing.videoFormat,
          onChanged: (v) => notifier.update(
            (s) =>
                s.copyWith(processing: s.processing.copyWith(videoFormat: v)),
          ),
        ),
        settingsText(
          context,
          label: l10n.downloadContainer,
          value: processing.container,
          onChanged: (v) => notifier.update(
            (s) => s.copyWith(processing: s.processing.copyWith(container: v)),
          ),
        ),
      ],
    );
  }
}
