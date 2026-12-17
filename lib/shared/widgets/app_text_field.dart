import 'package:material_ui/material_ui.dart';

/// Single-line form input used by the auth and settings screens.
///
/// Rounded, softly filled, with an optional leading icon and placeholder. The
/// border picks up `colorScheme.primary` while focused. Every visible string
/// comes from the caller; only theme colors are used.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.leadingIcon,
    this.errorText,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.autofocus = false,
    this.focusNode,
    this.autofillHints,
    this.suffixIcon,
    this.radius = 16,
  });

  final TextEditingController controller;

  /// Placeholder shown while the field is empty.
  final String hintText;

  /// Optional leading glyph, e.g. a person or mail icon.
  final IconData? leadingIcon;

  /// Shown under the field and tints the border when set.
  final String? errorText;

  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool autofocus;
  final FocusNode? focusNode;
  final Iterable<String>? autofillHints;
  final Widget? suffixIcon;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: colors.outlineVariant),
    );

    return TextField(
      controller: controller,
      enabled: enabled,
      autofocus: autofocus,
      focusNode: focusNode,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      autofillHints: autofillHints,
      style: theme.textTheme.bodyLarge,
      decoration: InputDecoration(
        hintText: hintText,
        errorText: errorText,
        filled: true,
        fillColor: enabled ? colors.surfaceContainerLow : colors.surfaceContainerHighest,
        hintStyle: theme.textTheme.bodyLarge?.copyWith(
          color: colors.onSurfaceVariant,
        ),
        prefixIcon: leadingIcon == null
            ? null
            : Icon(leadingIcon, size: 20, color: colors.onSurfaceVariant),
        prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        border: shape,
        enabledBorder: shape,
        disabledBorder: shape,
        focusedBorder: shape.copyWith(
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        errorBorder: shape.copyWith(
          borderSide: BorderSide(color: colors.error),
        ),
        focusedErrorBorder: shape.copyWith(
          borderSide: BorderSide(color: colors.error, width: 1.5),
        ),
      ),
    );
  }
}
