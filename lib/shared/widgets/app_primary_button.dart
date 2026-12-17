import 'package:aqdy/core/theme/app_brand_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Primary call-to-action button.
///
/// Full-width and stadium-shaped, filled with the Aqdy brand gradient from the
/// [AppBrandColors] theme extension and a trailing arrow. The gradient runs start-to-end and the arrow
/// mirrors, so the whole button flips with the text direction in Arabic.
class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward,
    this.height = 56,
    this.gradient,
    this.foregroundColor,
  });

  final String label;

  /// A null callback renders the button disabled: neutral fill, no ripple.
  final VoidCallback? onPressed;

  /// Trailing glyph; pass null for a label-only button.
  final IconData? icon;

  final double height;

  /// Overrides the theme's [AppBrandColors.gradient].
  final Gradient? gradient;

  /// Text and icon color; defaults to the theme's [AppBrandColors.onGradient].
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final brand = theme.extension<AppBrandColors>() ?? AppBrandColors.brand;
    final isEnabled = onPressed != null;
    final radius = BorderRadius.circular(height / 2);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    // Resolve the directional stops ourselves: a BoxDecoration is painted with
    // a null text direction in this path, which silently falls back to LTR.
    final paintDirection = isRtl ? TextDirection.rtl : TextDirection.ltr;
    final sourceGradient = gradient ?? brand.gradient;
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
          ? foregroundColor ?? brand.onGradient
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
              // The outer Semantics already carries the label: exclude the
              // Text so screen readers do not announce it twice.
              child: ExcludeSemantics(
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
                      Icon(icon, size: 20, color: textStyle?.color),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
