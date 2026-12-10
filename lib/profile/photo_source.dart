import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Where a Patient's new photo comes from. Widget tests swap in a fake, so
/// they need no camera or gallery. Each method returns a square 512 px JPEG,
/// or null when the Patient backs out.
abstract interface class PhotoSource {
  Future<Uint8List?> takePhoto();
  Future<Uint8List?> chooseFromGallery();
}

/// The Patient turned the camera off for HANDS in the system settings.
class CameraDenied implements Exception {
  const CameraDenied();
}

/// A square centre crop of [bytes], resized to 512 px, as a JPEG.
/// Throws [FormatException] when [bytes] is not an image.
Uint8List squareJpeg(Uint8List bytes) {
  final image = img.decodeImage(bytes);
  if (image == null) throw const FormatException('Not an image');
  // bakeOrientation: camera photos often rely on an EXIF rotation.
  return img.encodeJpg(
    img.copyResizeCropSquare(img.bakeOrientation(image), size: 512),
    quality: 85,
  );
}

/// The device camera and gallery, through `image_picker`.
class DevicePhotoSource implements PhotoSource {
  final _picker = ImagePicker();

  @override
  Future<Uint8List?> takePhoto() async {
    try {
      return await _pick(ImageSource.camera);
    } on PlatformException catch (e) {
      if (e.code == 'camera_access_denied') throw const CameraDenied();
      rethrow;
    }
  }

  @override
  Future<Uint8List?> chooseFromGallery() => _pick(ImageSource.gallery);

  Future<Uint8List?> _pick(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      // Let the platform shrink it before Dart decodes it.
      maxWidth: 1024,
      maxHeight: 1024,
    );
    if (file == null) return null;
    return compute(squareJpeg, await file.readAsBytes());
  }
}
