import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snarf/features/settings/data/storage_report.dart';

void main() {
  test('sums finished and unfinished files', () async {
    final dir = await Directory.systemTemp.createTemp('snarf_storage');
    addTearDown(() => dir.delete(recursive: true));
    await File('${dir.path}/a.mp4').writeAsBytes([1, 2, 3]);
    await File('${dir.path}/b.part').writeAsBytes([1, 2]);

    final report = await scanStorage(dir.path);
    expect(report.fileCount, 1);
    expect(report.totalBytes, 3);
    expect(report.partCount, 1);
    expect(report.partBytes, 2);

    // A fresh `.part` may belong to an in-progress download: it survives.
    final freed = await deletePartFiles(dir.path);
    expect(freed, 0);
    expect(File('${dir.path}/b.part').existsSync(), isTrue);
  });

  test('deletes old .part files and reports the bytes freed', () async {
    final dir = await Directory.systemTemp.createTemp('snarf_storage');
    addTearDown(() => dir.delete(recursive: true));
    final fresh = File('${dir.path}/fresh.part');
    await fresh.writeAsBytes([1, 2]);
    final old = File('${dir.path}/old.part');
    await old.writeAsBytes([3, 4, 5]);
    await old.setLastModified(
      DateTime.now().subtract(const Duration(hours: 2)),
    );

    final freed = await deletePartFiles(dir.path);
    expect(freed, 3);
    expect(fresh.existsSync(), isTrue);
    expect(old.existsSync(), isFalse);
  });

  test('missing directory reports zeros', () async {
    final report = await scanStorage('/definitely/not/here');
    expect(report.totalBytes, 0);
    expect(report.fileCount, 0);
    expect(report.partBytes, 0);
    expect(report.partCount, 0);
  });
}
