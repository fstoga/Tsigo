import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Triggers a direct `.ics` file download in the browser so iPhone Safari and
/// Android Chrome open the native Calendar app in one tap.
abstract final class IcsDownloader {
  static bool download({required String filename, required String icsContent}) {
    try {
      final blob = web.Blob(
        <JSAny>[icsContent.toJS].toJS,
        web.BlobPropertyBag(type: 'text/calendar;charset=utf-8'),
      );
      final url = web.URL.createObjectURL(blob);
      final anchor = web.HTMLAnchorElement()
        ..href = url
        ..download = filename;
      anchor.click();
      web.URL.revokeObjectURL(url);
      return true;
    } on Object {
      return false;
    }
  }
}
