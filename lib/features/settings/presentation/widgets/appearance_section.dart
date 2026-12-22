import 'package:aqdy/features/settings/l10n/generated/settings_l10n_extension.dart';
import 'package:aqdy/shared/widgets/section_card.dart';
import 'package:material_ui/material_ui.dart';

/// System / Light / Dark segmented choice.
class AppearanceSection extends StatelessWidget {
  const AppearanceSection({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final ThemeMode selected;
  final ValueChanged<ThemeMode>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.settingsL10n;

    return SectionCard(
      title: l10n.appearanceTitle,
      icon: Icons.palette_outlined,
      child: Center(
        child: SegmentedButton<ThemeMode>(
          segments: [
            ButtonSegment(
              value: ThemeMode.system,
              icon: const Icon(Icons.brightness_auto_outlined),
              label: _ShrinkToFitLabel(l10n.themeSystem),
            ),
            ButtonSegment(
              value: ThemeMode.light,
              icon: const Icon(Icons.light_mode_outlined),
              label: _ShrinkToFitLabel(l10n.themeLight),
            ),
            ButtonSegment(
              value: ThemeMode.dark,
              icon: const Icon(Icons.dark_mode_outlined),
              label: _ShrinkToFitLabel(l10n.themeDark),
            ),
          ],
          selected: {selected},
          showSelectedIcon: false,
          onSelectionChanged: onChanged == null
              ? null
              : (selection) => onChanged!(selection.first),
        ),
      ),
    );
  }
}

/// Keeps a segment label on one line by scaling it down when the segment is
/// too narrow (e.g. 360 dp phones) instead of wrapping mid-word.
class _ShrinkToFitLabel extends StatelessWidget {
  const _ShrinkToFitLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1));
  }
}
