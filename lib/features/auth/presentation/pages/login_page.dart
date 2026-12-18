import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/l10n/generated/auth_l10n_extension.dart';
import 'package:aqdy/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:aqdy/features/auth/presentation/cubit/login_cubit.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_messages.dart';
import 'package:aqdy/features/auth/presentation/widgets/password_field.dart';
import 'package:aqdy/features/auth/presentation/widgets/password_reset_sheet.dart';
import 'package:aqdy/shared/widgets/app_primary_button.dart';
import 'package:aqdy/shared/widgets/app_text_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Authentication screen A: email/password or Google, and "Forgot password?".
/// Needs a [LoginCubit] and a [PasswordResetCubit].
class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.onSignedIn,
    required this.onGoToSignUp,
  });

  final ValueChanged<SignInOutcome> onSignedIn;
  final VoidCallback onGoToSignUp;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _forgotPassword() async {
    final sent = await showPasswordResetSheet(
      context,
      initialEmail: _email.text.trim(),
    );
    if (!sent || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.authL10n.resetLinkSent)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n;
    return BlocConsumer<LoginCubit, AuthFormState>(
      listener: (context, state) {
        if (state is AuthFormSuccess) widget.onSignedIn(state.outcome);
      },
      builder: (context, state) {
        final cubit = context.read<LoginCubit>();
        final busy = state.isSubmitting;
        void submit() =>
            cubit.submit(email: _email.text, password: _password.text);

        return AuthFormLayout(
          title: l10n.loginTitle,
          subtitle: l10n.loginSubtitle,
          busy: busy,
          children: [
            LabeledField(
              label: l10n.emailLabel,
              child: AppTextField(
                controller: _email,
                hintText: l10n.emailHint,
                leadingIcon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                errorText: l10n.fieldErrorText(
                  state.fieldError(AuthField.email),
                ),
              ),
            ),
            const SizedBox(height: 16),
            PasswordField(
              controller: _password,
              isNewPassword: false,
              errorText: l10n.fieldErrorText(
                state.fieldError(AuthField.password),
              ),
              onSubmitted: busy ? null : (_) => submit(),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: busy ? null : _forgotPassword,
                child: Text(l10n.forgotPassword),
              ),
            ),
            AuthErrorText(state: state),
            const SizedBox(height: 24),
            AppPrimaryButton(
              label: l10n.loginButton,
              onPressed: busy ? null : submit,
            ),
            const OrDivider(),
            GoogleButton(
              label: l10n.continueWithGoogle,
              onPressed: busy ? null : cubit.signInWithGoogle,
            ),
            SwitchAuthLink(
              prompt: l10n.noAccountPrompt,
              action: l10n.goToSignUp,
              onTap: widget.onGoToSignUp,
            ),
          ],
        );
      },
    );
  }
}
