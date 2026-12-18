import 'package:aqdy/features/auth/l10n/generated/auth_l10n_extension.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:aqdy/shared/widgets/app_text_field.dart';
import 'package:material_ui/material_ui.dart';

/// Labeled email input of the auth screens and the password reset sheet.
class EmailField extends StatelessWidget {
  const EmailField({
    super.key,
    required this.controller,
    this.errorText,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String? errorText;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n;
    return LabeledField(
      label: l10n.emailLabel,
      child: AppTextField(
        controller: controller,
        hintText: l10n.emailHint,
        leadingIcon: Icons.mail_outline,
        keyboardType: TextInputType.emailAddress,
        textInputAction: textInputAction,
        autofillHints: const [AutofillHints.email],
        errorText: errorText,
        onSubmitted: onSubmitted,
      ),
    );
  }
}
