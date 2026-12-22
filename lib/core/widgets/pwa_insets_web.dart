import 'package:web/web.dart' as web;

/// Detects when Tsigo is running as an installed Android WebAPK / standalone
/// PWA, where Android 15 edge-to-edge mode can overlap the status bar while
/// reporting `0px` safe-area padding to Flutter Web.
abstract final class PwaInsets {
  static bool get isAndroidStandalonePwa {
    try {
      final ua = web.window.navigator.userAgent.toLowerCase();
      if (!ua.contains('android')) return false;
      return web.window.matchMedia('(display-mode: standalone)').matches;
    } on Object {
      return false;
    }
  }
}
