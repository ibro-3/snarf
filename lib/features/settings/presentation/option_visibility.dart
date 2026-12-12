import 'package:flutter/foundation.dart' show TargetPlatform;

/// Whether the "Cookies from browser" field is offered on [platform].
///
/// Android cannot read desktop browser cookie stores, so the option is hidden
/// there. Everything else (desktop, iOS) keeps it.
bool showCookiesFromBrowser(TargetPlatform platform) =>
    platform != TargetPlatform.android;

/// Whether the yt-dlp/ffmpeg/aria2c binary path fields are offered on
/// [platform].
///
/// Android ships the tools as native libraries, so there is nothing to point
/// at. Desktop platforms keep the manual paths.
bool showBinaryPaths(TargetPlatform platform) =>
    platform != TargetPlatform.android;
