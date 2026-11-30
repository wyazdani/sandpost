// Browser-only file helpers, written against `package:web` (the replacement
// for the deprecated `dart:html`, and WASM-compatible).
import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// A `blob:` URL for [bytes]. Release it with [revokeObjectUrl] when done.
String createObjectUrl(Uint8List bytes, String contentType) {
  final web.Blob blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: contentType),
  );
  return web.URL.createObjectURL(blob);
}

void revokeObjectUrl(String url) {
  web.URL.revokeObjectURL(url);
}

/// Makes the browser save [bytes] as [filename].
void saveBytesAsFile(Uint8List bytes, String filename, String contentType) {
  final String url = createObjectUrl(bytes, contentType);

  final web.HTMLAnchorElement anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename
    ..style.display = 'none';

  // Some browsers only start the download for anchors that are in the document.
  web.document.body!.append(anchor);
  anchor.click();
  anchor.remove();

  // Revoking immediately can cancel the download in some browsers; give the
  // browser a moment to start reading the blob first.
  Timer(const Duration(seconds: 2), () => revokeObjectUrl(url));
}
