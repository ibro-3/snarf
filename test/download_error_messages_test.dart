import 'package:flutter_test/flutter_test.dart';
import 'package:snarf/features/download/data/download_error_messages.dart';

void main() {
  test('classifies common yt-dlp failures', () {
    expect(
      classifyDownloadError(
        'ERROR: Unable to download webpage: getaddrinfo failed',
      ),
      DownloadErrorKind.network,
    );
    expect(
      classifyDownloadError('ERROR: Video unavailable'),
      DownloadErrorKind.unavailable,
    );
    expect(
      classifyDownloadError('ERROR: Unsupported URL: https://example.com'),
      DownloadErrorKind.unsupportedSite,
    );
    expect(
      classifyDownloadError('OSError: [Errno 28] No space left on device'),
      DownloadErrorKind.diskSpace,
    );
    expect(
      classifyDownloadError(
        'ERROR: Sign in to confirm your age. Use --cookies',
      ),
      DownloadErrorKind.cookies,
    );
    expect(
      classifyDownloadError('something odd happened'),
      DownloadErrorKind.unknown,
    );
  });
}
