import 'package:web/web.dart' as web;

/// Browser user agent — web builds only.
String get browserUserAgent => web.window.navigator.userAgent;
