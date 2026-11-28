// The browser tab icon follows the accent swatch on the web, the way the
// launcher icon does on Android. No-op everywhere else.
export 'favicon_stub.dart' if (dart.library.js_interop) 'favicon_web.dart';
