import 'package:material_ui/material_ui.dart';

/// Primary call-to-action button.
///
/// Full-width and stadium-shaped, filled with the Aqdy blue-to-violet brand
/// gradient and a trailing arrow. The gradient runs start-to-end and the arrow
/// mirrors, so the whole button flips with the text direction in Arabic.
class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward,
    this.height = 56,
    this.gradient,
    this.foregroundColor = Colors.white,
  });

  /// Brand gradient used when [gradient] is not supplied.
  ///
  /// It is a brand asset rather than a theme token, so it lives here; pass
  /// [gradient] to override it.
  static const LinearGradient brandGradient = LinearGradient(
    begin: AlignmentDirectional.centerStart,
    end: AlignmentDirectional.centerEnd,
    colors: [Color(0xFF2B4FE8), Color(0xFF9B2BE8)],
  );

  final String label;

  /// A null callback renders the button disabled: neutral fill, no ripple.
  final VoidCallback? onPressed;

  /// Trailing glyph; pass null for a label-only button.
  final IconData? icon;

  final double height;

  /// Overrides [brandGradient].
  final Gradient? gradient;

  /// Text and icon color; white is the designed on-gradient color.
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isEnabled = onPressed != null;
    final radius = BorderRadius.circular(height / 2);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    // Resolve the directional stops ourselves: a BoxDecoration is painted with
    // a null text direction in this path, which silently falls back to LTR.
    final paintDirection = isRtl ? TextDirection.rtl : TextDirection.ltr;
    final sourceGradient = gradient ?? brandGradient;
    final resolvedGradient = sourceGradient is LinearGradient
        ? LinearGradient(
            begin: sourceGradient.begin.resolve(paintDirection),
            end: sourceGradient.end.resolve(paintDirection),
            colors: sourceGradient.colors,
            stops: sourceGradient.stops,
            tileMode: sourceGradient.tileMode,
            transform: sourceGradient.transform,
          )
        : sourceGradient;

    final textStyle = theme.textTheme.titleMedium?.copyWith(
      color: isEnabled
          ? foregroundColor
          : colors.onSurfaceVariant.withValues(alpha: 0.6),
      fontWeight: FontWeight.w600,
    );

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: isEnabled ? resolvedGradient : null,
            color: isEnabled ? null : colors.surfaceContainerHighest,
            borderRadius: radius,
          ),
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      style: textStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  if (icon != null) ...[
                    const SizedBox(width: 8),
                    // No manual Transform here: Material's directional glyphs
                    // (Icons.arrow_forward has matchTextDirection: true) are
                    // already mirrored by Icon in RTL. Flipping on top of that
                    // would cancel the framework's mirror and point the wrong
                    // way in Arabic.
                    Icon(
                      icon,
                      size: 20,
                      color: textStyle?.color,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
