import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/widgets/pwa_insets.dart';

/// Soft, translucent frosted-slate backdrop shared across Tsigo screens.
///
/// Wraps its child in [SafeArea] and adds a fallback top inset on installed
/// Android 15 standalone PWAs where Chrome draws edge-to-edge while reporting
/// `0px` safe-area padding to Flutter Web.
class TsigoBackdrop extends StatelessWidget {
  const TsigoBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tokens = context.tsigoColors;
    final mediaPadding = MediaQuery.paddingOf(context);
    final needsAndroidPwaTopFallback =
        PwaInsets.isAndroidStandalonePwa && mediaPadding.top == 0;
    final needsAndroidPwaBottomFallback =
        PwaInsets.isAndroidStandalonePwa && mediaPadding.bottom == 0;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Color(0xFF20242E), // Soft translucent graphite top
                  Color(0xFF171A21), // Balanced charcoal mid
                  Color(0xFF13161C), // Calm deep slate bottom
                ],
                stops: <double>[0.0, 0.48, 1.0],
              )
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[const Color(0xFFF5F6FA), tokens.canvas],
              ),
      ),
      child: SafeArea(
        minimum: EdgeInsets.only(
          top: needsAndroidPwaTopFallback ? 28 : 0,
          bottom: needsAndroidPwaBottomFallback ? 12 : 0,
        ),
        child: child,
      ),
    );
  }
}
