import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Captured or picked image payload ready for validation and AI parsing.
typedef PickedReceiptImage = ({Uint8List bytes, String mimeType, String path});

/// Abstraction over platform image picking so `ReceiptScannerBloc` stays fully
/// testable without hardware channels.
abstract interface class ReceiptImagePickerService {
  /// Captures a receipt photo using the device camera.
  Future<PickedReceiptImage?> pickFromCamera();

  /// Selects a receipt photo from the device gallery.
  Future<PickedReceiptImage?> pickFromGallery();
}

/// Default implementation backed by `image_picker`.
class ImagePickerReceiptService implements ReceiptImagePickerService {
  /// Creates an [ImagePickerReceiptService].
  new({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedReceiptImage?> pickFromCamera() => _pick(ImageSource.camera);

  @override
  Future<PickedReceiptImage?> pickFromGallery() => _pick(ImageSource.gallery);

  Future<PickedReceiptImage?> _pick(ImageSource source) async {
    final file = await _picker.pickImage(source: source, imageQuality: 88);
    if (file == null) {
      return null;
    }
    final bytes = await file.readAsBytes();
    return (bytes: bytes, mimeType: _inferMimeType(file.path), path: file.path);
  }

  static String _inferMimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) {
      return 'image/png';
    }
    if (lower.endsWith('.webp')) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }
}
