import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Compresses large receipt photos before encoding and uploading to the Edge
/// Function.
abstract interface class ReceiptImageCompressor {
  /// Returns compressed JPEG/image bytes for [bytes].
  Future<Uint8List> compress(Uint8List bytes);
}

/// Default platform implementation using `flutter_image_compress` (max 1600px,
/// quality 82), falling back safely to original bytes on unsupported hosts.
class FlutterReceiptImageCompressor implements ReceiptImageCompressor {
  /// Creates a [FlutterReceiptImageCompressor].
  const new();

  @override
  Future<Uint8List> compress(Uint8List bytes) async {
    try {
      final result = await FlutterImageCompress.compressWithList(
        bytes,
        minWidth: 1600,
        minHeight: 1600,
        quality: 82,
      );
      return result.isEmpty ? bytes : result;
    } on Object {
      // Unsupported desktop/headless test runtime: return original bytes.
      return bytes;
    }
  }
}
