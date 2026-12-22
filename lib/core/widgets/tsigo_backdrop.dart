import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/theme.dart';

/// Soft, translucent frosted-slate backdrop shared across Tsigo screens.
///
/// Replaces harsh pure-black backgrounds with a refined Apple-style graphite
/// gradient and subtle top ambient glow.
class TsigoBackdrop extends StatelessWidget {
  const TsigoBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tokens = context.tsigoColors;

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
      child: SafeArea(child: child),
    );
  }
}
