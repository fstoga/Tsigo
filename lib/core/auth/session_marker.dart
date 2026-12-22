import 'package:tsigo/core/auth/session_marker_stub.dart'
    if (dart.library.js_interop) 'package:tsigo/core/auth/session_marker_web.dart'
    as impl;

/// Cross-platform volatile session marker used to enforce the
/// "Keep me signed in" checkbox across Web (sessionStorage) and Desktop/Mobile
/// (process memory).
abstract final class SessionMarker {
  static bool hasActiveSession() => impl.hasActiveSession();
  static void markActive() => impl.markActiveSession();
  static void clear() => impl.clearActiveSession();
}
