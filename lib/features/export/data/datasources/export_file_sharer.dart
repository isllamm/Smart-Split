import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Abstraction saving exported binaries and opening the OS share sheet.
abstract interface class ExportFileSharer {
  /// Writes [bytes] to temporary storage and shares the resulting file.
  /// Returns the absolute saved file path.
  Future<String> saveAndShare({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    String? shareText,
  });
}

/// Default implementation backed by `path_provider` and `share_plus`.
class SharePlusExportFileSharer implements ExportFileSharer {
  /// Creates a [SharePlusExportFileSharer].
  const new();

  @override
  Future<String> saveAndShare({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    String? shareText,
  }) async {
    final dir = await _resolveTempDir();
    final safeName = fileName.replaceAll(RegExp(r'[^\w.\-]'), '_');
    final file = File(p.join(dir.path, safeName));
    await file.writeAsBytes(bytes, flush: true);

    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: mimeType)],
          text: shareText,
        ),
      );
    } on MissingPluginException {
      // Headless widget/unit tests lack native share sheet plugins.
    } on PlatformException {
      // Gracefully keep file path accessible when share intent is unavailable.
    }

    return file.path;
  }

  Future<Directory> _resolveTempDir() async {
    try {
      return await getTemporaryDirectory();
    } on MissingPluginException {
      return Directory.systemTemp;
    } on PlatformException {
      return Directory.systemTemp;
    }
  }
}
