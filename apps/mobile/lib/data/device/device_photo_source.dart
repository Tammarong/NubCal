import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as photo;
import 'package:image_picker/image_picker.dart';

import '../../domain/services/meal_photo_source.dart';

class DevicePhotoSource implements MealPhotoSource {
  DevicePhotoSource() : _picker = ImagePicker();

  final ImagePicker _picker;

  @override
  Future<MealPhoto?> takePhoto() => _pick(ImageSource.camera);

  @override
  Future<MealPhoto?> chooseFromGallery() => _pick(ImageSource.gallery);

  @override
  Future<MealPhoto?> recoverLostPhoto() async {
    if (!Platform.isAndroid) return null;
    final files = (await _picker.retrieveLostData()).files;
    return files == null || files.isEmpty ? null : _PickedPhoto(files.first);
  }

  Future<MealPhoto?> _pick(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    return file == null ? null : _PickedPhoto(file);
  }
}

class _PickedPhoto implements MealPhoto {
  const _PickedPhoto(this._file);

  final XFile _file;

  @override
  Future<Uint8List> toJpeg() async {
    if (await _file.length() > 16 * 1024 * 1024) throw const FormatException();
    return compute(_prepareImage, await _file.readAsBytes());
  }
}

Uint8List _prepareImage(Uint8List data) {
  final decoded = photo.decodeImage(data);
  if (decoded == null) throw const FormatException();
  final oriented = photo.bakeOrientation(decoded);
  final longest = oriented.width > oriented.height
      ? oriented.width
      : oriented.height;
  final normalized = longest > 1000
      ? photo.copyResize(
          oriented,
          width: oriented.width >= oriented.height ? 1000 : null,
          height: oriented.height > oriented.width ? 1000 : null,
        )
      : oriented;
  normalized.exif = photo.ExifData();
  return photo.encodeJpg(normalized, quality: 79);
}
