import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../../constants/strings_mts.dart';

class ShareProvider {
  static const _logPrefixes = ['exolvesdk', 'sdk', 'voip'];
  static final ShareProvider _instance = ShareProvider._initial();
  factory ShareProvider() {
    return _instance;
  }

  ShareProvider._initial();

  Directory? _docDir;
  Directory? _tempDir;

  Future<String> share(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    _docDir ??= await getApplicationDocumentsDirectory();
    _tempDir ??= await getTemporaryDirectory();

    cleanup();
    copyFiles();
    var files = getFiles();
    String str = '';
    for (var file in files) {
      str += "${file.name}\n";
    }

    if (files.isEmpty) {
      return StringsMts.shareNoFiles;
    }

    await SharePlus.instance.share(
      ShareParams(
        files: files,
        subject: "Log files",
        text: "$str\n${files.length} file(s) total",
        sharePositionOrigin: box!.localToGlobal(Offset.zero) & box.size,
      ),
    );

    cleanup();
    return 'Operation finished\n${files.length} file(s)';
  }

  Directory getDstDir() {
    return Directory('${_tempDir?.path}/temp');
  }

  Directory _sourceDirectory() {
    return Directory(
      Platform.isAndroid
          ? '${_docDir?.parent.path}/files/logs'
          : '${_docDir?.path}',
    );
  }

  Future<int> removeOldLogs() async {
    _docDir ??= await getApplicationDocumentsDirectory();
    final source = _sourceDirectory();
    if (!await source.exists()) return 0;

    final entries = await source.list(followLinks: false).toList();
    final files = entries
        .whereType<File>()
        .where((file) => file.path.endsWith('.log'))
        .toList();
    // SDK filenames include a sortable timestamp. Keep the newest of each type.
    files.sort((a, b) => b.path.compareTo(a.path));
    var removed = 0;
    for (final prefix in _logPrefixes) {
      final olderLogs = files
          .where((file) => file.uri.pathSegments.last.startsWith(prefix))
          .skip(1);
      for (final file in olderLogs) {
        try {
          await file.delete();
          removed++;
        } on FileSystemException {
          // The SDK may have already rotated the file out.
          if (await file.exists()) rethrow;
        }
      }
    }
    return removed;
  }

  copyFiles() {
    final srcDir = _sourceDirectory();
    final dir = getDstDir();
    dir.createSync();
    for (var entry in srcDir.listSync(recursive: false, followLinks: false)) {
      if (entry.statSync().type == FileSystemEntityType.file) {
        var name = entry.uri.pathSegments.last.toString();
        if (_logPrefixes.any(name.startsWith)) {
          File(entry.path).copySync('${dir.path}/$name');
        }
      }
    }
  }

  cleanup() {
    final dir = getDstDir();
    if (dir.existsSync()) {
      dir.deleteSync(recursive: true);
    }
  }

  List<XFile> getFiles() {
    var files = getDstDir()
        .listSync(recursive: false, followLinks: false)
        .map((entry) => XFile(entry.path))
        .toList();
    files.sort((a, b) => a.path.compareTo(b.path));
    return files;
  }
}
