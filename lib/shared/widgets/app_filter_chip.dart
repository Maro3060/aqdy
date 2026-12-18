import 'package:material_ui/material_ui.dart';

/// Stadium-shaped filter chip used by history and notifications.
///
/// Selected: primary fill with onPrimary text. Unselected: outlined with
/// outlineVariant border and onSurfaceVariant text. Toggling calls [onSelected].
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return FilterChip(
      label: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: selected ? colors.onPrimary : colors.onSurfaceVariant,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      selected: selected,
      onSelected: onSelected,
      shape: const StadiumBorder(),
      side: BorderSide(
        color: selected ? colors.primary : colors.outlineVariant,
      ),
      backgroundColor: selected ? colors.primary : colors.surfaceContainerLow,
      selectedColor: colors.primary,
      checkmarkColor: colors.onPrimary,
      labelPadding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
    );
  }
}
