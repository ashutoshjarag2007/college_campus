import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:share_plus/share_plus.dart';
import 'package:web/web.dart' as web;

/// Downloads on web, shares/saves on other platforms.
Future<void> shareOrDownload(
  Uint8List bytes,
  String fileName,
  String mime,
) async {
  if (kIsWeb) {
    downloadWeb(bytes, fileName, mime);
    return;
  }
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, name: fileName, mimeType: mime)],
    ),
  );
}

/// Triggers a browser file download (web only).
void downloadWeb(Uint8List bytes, String fileName, String mime) {
  final blob = web.Blob([bytes.toJS].toJS);
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  // Revoke after a delay — immediate revoke can race the download
  // in some browsers.
  // ignore: unawaited_futures
  Future<void>.delayed(
      const Duration(seconds: 10), () => web.URL.revokeObjectURL(url));
}
