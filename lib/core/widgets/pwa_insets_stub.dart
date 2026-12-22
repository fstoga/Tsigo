/// Non-web platforms receive accurate native WindowInsets via MediaQuery.
abstract final class PwaInsets {
  static bool get isAndroidStandalonePwa => false;
}
