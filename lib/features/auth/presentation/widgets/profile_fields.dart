import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/l10n/generated/auth_l10n_extension.dart';
import 'package:aqdy/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_messages.dart';
import 'package:aqdy/shared/widgets/app_text_field.dart';
import 'package:material_ui/material_ui.dart';

/// Full name, then age and gender side by side: shared by sign-up and
/// complete profile.
class ProfileFields extends StatelessWidget {
  const ProfileFields({
    super.key,
    required this.nameController,
    required this.ageController,
    required this.gender,
    required this.onGenderChanged,
    required this.state,
  });

  final TextEditingController nameController;
  final TextEditingController ageController;
  final Gender? gender;
  final ValueChanged<Gender?> onGenderChanged;
  final AuthFormState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n;
    final theme = Theme.of(context);
    final genderError = l10n.fieldErrorText(state.fieldError(AuthField.gender));
    final ageError = l10n.fieldErrorText(state.fieldError(AuthField.age));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabeledField(
          label: l10n.fullNameLabel,
          child: AppTextField(
            controller: nameController,
            hintText: l10n.fullNameHint,
            leadingIcon: Icons.badge_outlined,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            errorText: l10n.fieldErrorText(
              state.fieldError(AuthField.fullName),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: LabeledField(
                label: l10n.ageLabel,
                child: AppTextField(
                  controller: ageController,
                  hintText: l10n.ageHint,
                  leadingIcon: Icons.calendar_today_outlined,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  // The text goes under the row, where it has the full width;
                  // an empty error still marks the field red.
                  errorText: ageError == null ? null : '',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.genderLabel,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final (value, label) in [
                        (Gender.male, l10n.genderMale),
                        (Gender.female, l10n.genderFemale),
                      ])
                        _GenderChip(
                          label: label,
                          selected: gender == value,
                          onSelected: () => onGenderChanged(value),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        for (final error in [?ageError, ?genderError])
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 12, top: 4),
            child: Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}

/// Stadium choice chip with a radio mark, as in the gender-chips frame.
class _GenderChip extends StatelessWidget {
  const _GenderChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ChoiceChip(
      label: Text(label),
      labelStyle: theme.textTheme.labelMedium,
      labelPadding: const EdgeInsetsDirectional.only(start: 2, end: 4),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
      visualDensity: VisualDensity.compact,
      selected: selected,
      showCheckmark: false,
      avatar: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        size: 16,
        color: selected ? colors.primary : colors.onSurfaceVariant,
      ),
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
        ),
      ),
      onSelected: (_) => onSelected(),
    );
  }
}
