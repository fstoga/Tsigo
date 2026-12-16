import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/theme.dart';

/// Option item for [IosSegmentedControl].
final class IosSegment<T> {
  const IosSegment({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// Clean Apple iOS-style segmented control with equal-width symmetric tabs
/// and crisp high-contrast active pill.
class IosSegmentedControl<T> extends StatelessWidget {
  const IosSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<IosSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeBg = isDark ? const Color(0xFF2C2C33) : const Color(0xFFFFFFFF);
    final onSurface = Theme.of(context).colorScheme.onSurface;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: tokens.cardElevated,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Row(
        children: [
          for (final segment in segments)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(segment.value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: segment.value == selected
                        ? activeBg
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: segment.value == selected && !isDark
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 6,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (segment.icon != null) ...[
                        Icon(
                          segment.icon,
                          size: 15,
                          color: segment.value == selected
                              ? onSurface
                              : tokens.mutedText,
                        ),
                        const SizedBox(width: 5),
                      ],
                      Flexible(
                        child: Text(
                          segment.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: segment.value == selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            letterSpacing: -0.1,
                            color: segment.value == selected
                                ? onSurface
                                : tokens.mutedText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
