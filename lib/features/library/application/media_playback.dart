import 'package:path/path.dart' as p;

/// Extensions ExoPlayer can preview on Android.
///
/// ExoPlayer's default extractors cover the common container and audio
/// formats below; anything else (documents, archives, unknown files) opens
/// with the system app chooser instead.
const Set<String> kPreviewExtensions = {
  'mp4',
  'mkv',
  'webm',
  'm4a',
  'mp3',
  'ogg',
  'opus',
  'flac',
  'wav',
};

/// Whether [path] names a file ExoPlayer can play.
///
/// Uses `package:path`'s extension rules (a leading dot keeps a file
/// extension-less), lowercases the result and checks [kPreviewExtensions].
/// An empty extension is never previewable.
bool canPreview(String path) {
  final extension = p.extension(path).toLowerCase();
  if (extension.isEmpty) return false;
  return kPreviewExtensions.contains(extension.substring(1));
}

/// Whether a saved download has a path the in-app player can open.
///
/// [DownloadTask.filePath] is nullable (legacy entries and unfinished
/// downloads), so the Play action requires a non-null path *and* a supported
/// extension.
bool canPreviewFile(String? path) => path != null && canPreview(path);
