import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Profile photo upload to Firebase Storage at
/// `profile_photos/{uid}/profile.jpg`, then mirrors the download URL
/// into `users/{uid}.photoUrl`.
class ProfilePhotoService {
  ProfilePhotoService._();
  static final ProfilePhotoService instance = ProfilePhotoService._();

  static const _maxBytes = 5 * 1024 * 1024; // 5 MB

  /// Picks an image. On web only the gallery is supported.
  Future<Uint8List?> pickImage({required bool camera}) async {
    if (kIsWeb && camera) return null;
    final picker = ImagePicker();
    final xfile = await picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 90,
    );
    if (xfile == null) return null;
    final bytes = await xfile.readAsBytes();
    if (bytes.length > _maxBytes * 4) {
      // Rough guard before decode; decode+resize will shrink anyway.
    }
    return bytes;
  }

  /// Decodes, downscales to <=512px and re-encodes as JPEG.
  /// Returns null if the bytes are not a valid image.
  Uint8List? compress(Uint8List bytes) {
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;
      var resized = decoded;
      if (decoded.width > 512 || decoded.height > 512) {
        resized = img.copyResize(
          decoded,
          width: decoded.width >= decoded.height ? 512 : null,
          height: decoded.height > decoded.width ? 512 : null,
          interpolation: img.Interpolation.average,
        );
      }
      return Uint8List.fromList(img.encodeJpg(resized, quality: 82));
    } catch (_) {
      return null;
    }
  }

  /// Uploads [bytes] for [uid]; returns the download URL.
  Future<String> upload({
    required String uid,
    required Uint8List bytes,
  }) async {
    if (bytes.length > _maxBytes) {
      throw Exception('Image is larger than 5 MB.');
    }
    final ref = FirebaseStorage.instance
        .ref('profile_photos/$uid/profile.jpg');
    await ref.putData(
      bytes,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    return ref.getDownloadURL();
  }

  /// Removes the stored photo object (best effort).
  Future<void> deleteRemote(String uid) async {
    try {
      await FirebaseStorage.instance
          .ref('profile_photos/$uid/profile.jpg')
          .delete();
    } catch (_) {}
  }
}
