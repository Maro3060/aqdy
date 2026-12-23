import 'package:aqdy/features/auth/l10n/generated/auth_l10n_extension.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:aqdy/shared/widgets/app_text_field.dart';
import 'package:material_ui/material_ui.dart';

/// Labeled password input with a show/hide toggle.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.isNewPassword,
    this.errorText,
    this.onSubmitted,
  });

  final TextEditingController controller;

  /// Sign-up hints the password manager to suggest a new one.
  final bool isNewPassword;
  final String? errorText;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n;
    return LabeledField(
      label: l10n.passwordLabel,
      child: AppTextField(
        controller: widget.controller,
        hintText: widget.isNewPassword
            ? l10n.newPasswordHint
            : l10n.passwordHint,
        leadingIcon: Icons.lock_outline,
        obscureText: _hidden,
        errorText: widget.errorText,
        textInputAction: TextInputAction.done,
        onSubmitted: widget.onSubmitted,
        autofillHints: [
          widget.isNewPassword
              ? AutofillHints.newPassword
              : AutofillHints.password,
        ],
        suffixIcon: IconButton(
          tooltip: _hidden ? l10n.showPassword : l10n.hidePassword,
          icon: Icon(
            _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
    );
  }
}
