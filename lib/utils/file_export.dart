// Platform-conditional file export.
// Web builds get browser downloads; other platforms get the share sheet.
export 'file_export_stub.dart'
    if (dart.library.js_interop) 'file_export_web_impl.dart';
