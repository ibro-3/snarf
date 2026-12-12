import 'dart:io';

import 'package:path/path.dart' as p;

/// Disk usage of the download output directory: finished files and unfinished
/// `.part` files are summed separately so the files manager can offer to clean
/// the leftovers without touching completed downloads.
class StorageReport {
  const StorageReport({
    required this.totalBytes,
    required this.fileCount,
    required this.partBytes,
    required this.partCount,
  });

  /// Bytes used by finished files.
  final int totalBytes;

  /// Number of finished files.
  final int fileCount;

  /// Bytes used by unfinished `.part` files.
  final int partBytes;

  /// Number of unfinished `.part` files.
  final int partCount;
}

bool _isPart(String path) => p.extension(path) == '.part';

/// Files under [directory], recursively.
///
/// Never throws: a missing directory simply yields nothing, entries that
/// cannot be listed are skipped, and symlinks are not followed (so broken
/// links cannot surface as errors).
Stream<File> _listFiles(String directory) async* {
  final dir = Directory(directory);
  try {
    if (!await dir.exists()) return;
  } on Object {
    return;
  }
  try {
    // followLinks: false keeps symlinked directories out of the walk.
    final entities = dir.list(recursive: true, followLinks: false).handleError((
      Object _,
    ) {
      // Unreadable subdirectory: skip it and keep walking the rest.
    });
    await for (final entity in entities) {
      if (entity is File) yield entity;
    }
  } on Object {
    // The directory vanished or became unreadable mid-listing; keep whatever
    // was counted before that.
  }
}

/// Walks [directory] recursively and sums finished and unfinished files.
///
/// Never throws: a missing or unreadable directory reports zeros.
Future<StorageReport> scanStorage(String directory) async {
  var totalBytes = 0;
  var fileCount = 0;
  var partBytes = 0;
  var partCount = 0;

  await for (final file in _listFiles(directory)) {
    try {
      final length = await file.length();
      if (_isPart(file.path)) {
        partBytes += length;
        partCount++;
      } else {
        totalBytes += length;
        fileCount++;
      }
    } on Object {
      // Unreadable entry (permissions, race with a delete): skip it.
    }
  }

  return StorageReport(
    totalBytes: totalBytes,
    fileCount: fileCount,
    partBytes: partBytes,
    partCount: partCount,
  );
}

/// Deletes unfinished `.part` files under [directory] that are older than
/// [minAge].
///
/// In-progress and paused downloads keep their resume data in `.part` files,
/// so recent ones are left alone; the age filter mirrors the periodic cleanup
/// service. Returns the bytes freed. Files that cannot be deleted are left in
/// place and not counted.
Future<int> deletePartFiles(
  String directory, {
  Duration minAge = const Duration(hours: 1),
}) async {
  var freed = 0;
  final cutoff = DateTime.now().subtract(minAge);
  await for (final file in _listFiles(directory)) {
    if (!_isPart(file.path)) continue;
    try {
      final modified = await file.lastModified();
      if (modified.isAfter(cutoff)) continue;
      final length = await file.length();
      await file.delete();
      freed += length;
    } on Object {
      // Locked or inaccessible file: leave it for a later cleanup.
    }
  }
  return freed;
}
