import 'package:aqdy/features/settings/l10n/generated/settings_l10n_extension.dart';
import 'package:aqdy/shared/widgets/section_card.dart';
import 'package:material_ui/material_ui.dart';

/// English / Arabic segmented choice.
class LanguageSection extends StatelessWidget {
  const LanguageSection({
    super.key,
    required this.selectedCode,
    required this.onChanged,
  });

  final String selectedCode;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.settingsL10n;

    return SectionCard(
      title: l10n.languageTitle,
      icon: Icons.translate_outlined,
      child: Center(
        child: SegmentedButton<String>(
          segments: [
            ButtonSegment(value: 'en', label: Text(l10n.languageEnglish)),
            ButtonSegment(value: 'ar', label: Text(l10n.languageArabic)),
          ],
          selected: {selectedCode == 'ar' ? 'ar' : 'en'},
          showSelectedIcon: false,
          onSelectionChanged: onChanged == null
              ? null
              : (selection) => onChanged!(selection.first),
        ),
      ),
    );
  }
}
