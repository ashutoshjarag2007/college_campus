import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Non-web fallback: no browser download; share/save only.
void downloadWeb(Uint8List bytes, String fileName, String mime) {}

/// Shares/saves the file on non-web platforms.
Future<void> shareOrDownload(
  Uint8List bytes,
  String fileName,
  String mime,
) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, name: fileName, mimeType: mime)],
    ),
  );
}
