import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snarf/features/download/presentation/download_flow.dart';
import 'package:snarf/features/settings/data/app_settings.dart';
import 'package:snarf/l10n/app_localizations.dart';

void main() {
  test('download card is opt-in by default', () {
    const settings = AppSettings();
    expect(shouldShowDownloadCard(settings), isFalse);
    expect(shouldShowDownloadCard(settings, forceCard: true), isTrue);
  });

  test('download card still opens when the user re-enables it', () {
    const settings = AppSettings(
      behavior: BehaviorSettings(showDownloadCard: true),
    );
    expect(shouldShowDownloadCard(settings), isTrue);
  });

  test('default video format is best-quality mp4', () {
    final format = defaultVideoFormat(
      lookupAppLocalizations(const Locale('en')),
    );
    expect(format.id, 'bestvideo+bestaudio/best');
    expect(format.extension, 'mp4');
    expect(format.tier, 'best');
  });

  test('default audio format is best audio', () {
    final format = defaultAudioFormat(
      lookupAppLocalizations(const Locale('en')),
    );
    expect(format.id, 'bestaudio/best');
    expect(format.tier, 'audio');
    expect(format.hasVideo, isFalse);
  });
}
