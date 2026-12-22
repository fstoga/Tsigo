/// Non-web fallback: returns `false` so callers fall back to copying the `.ics`
/// text to the clipboard.
abstract final class IcsDownloader {
  static bool download({
    required String filename,
    required String icsContent,
  }) => false;
}
