import 'dart:typed_data';

/// A photo the user picked but the app has not decoded yet.
abstract interface class MealPhoto {
  /// Returns a resized JPEG without metadata such as location.
  ///
  /// Throws a [FormatException] when the photo is too large or not an image.
  Future<Uint8List> toJpeg();
}

abstract interface class MealPhotoSource {
  Future<MealPhoto?> takePhoto();
  Future<MealPhoto?> chooseFromGallery();

  /// Returns a photo taken just before Android closed the app, if there is one.
  Future<MealPhoto?> recoverLostPhoto();
}
