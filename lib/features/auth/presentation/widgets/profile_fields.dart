import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/l10n/generated/auth_l10n_extension.dart';
import 'package:aqdy/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_messages.dart';
import 'package:aqdy/shared/widgets/app_text_field.dart';
import 'package:material_ui/material_ui.dart';

/// Full name, gender and age: shared by sign-up and complete profile.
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          controller: nameController,
          hintText: l10n.fullNameHint,
          leadingIcon: Icons.person_outline,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          errorText: l10n.fieldErrorText(state.fieldError(AuthField.fullName)),
        ),
        const SizedBox(height: 16),
        Text(l10n.genderLabel, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        SegmentedButton<Gender>(
          segments: [
            ButtonSegment(value: Gender.male, label: Text(l10n.genderMale)),
            ButtonSegment(value: Gender.female, label: Text(l10n.genderFemale)),
          ],
          selected: {?gender},
          emptySelectionAllowed: true,
          showSelectedIcon: false,
          onSelectionChanged: (selection) =>
              onGenderChanged(selection.firstOrNull),
        ),
        if (genderError != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, top: 6),
            child: Text(
              genderError,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        const SizedBox(height: 16),
        AppTextField(
          controller: ageController,
          hintText: l10n.ageHint,
          leadingIcon: Icons.cake_outlined,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          errorText: l10n.fieldErrorText(state.fieldError(AuthField.age)),
        ),
      ],
    );
  }
}
