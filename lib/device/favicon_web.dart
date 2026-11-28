import 'dart:js_interop';

@JS('document.querySelector')
external _Link? _query(String selector);

extension type _Link(JSObject _) implements JSObject {
  external set href(String value);
}

/// Points the page's `<link rel="icon">` at the per-swatch favicon that
/// tool/generate_icons.js writes to `web/icons/favicon-<accent>.png`.
void setFaviconAccent(String accent) {
  _query('link[rel="icon"]')?.href = 'icons/favicon-$accent.png';
}
