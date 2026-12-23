import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/l10n/generated/auth_l10n_extension.dart';
import 'package:aqdy/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:aqdy/features/auth/presentation/cubit/sign_up_cubit.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_messages.dart';
import 'package:aqdy/features/auth/presentation/widgets/email_field.dart';
import 'package:aqdy/features/auth/presentation/widgets/password_field.dart';
import 'package:aqdy/features/auth/presentation/widgets/profile_fields.dart';
import 'package:aqdy/shared/widgets/app_primary_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Authentication screen B: create an account. Needs a [SignUpCubit].
class SignUpPage extends StatefulWidget {
  const SignUpPage({
    super.key,
    required this.onSignedIn,
    required this.onGoToLogin,
  });

  final ValueChanged<SignInOutcome> onSignedIn;
  final VoidCallback onGoToLogin;

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  Gender? _gender;

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n;
    // Sign up replaces login in the router, so without this the system back
    // button would leave the app.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onGoToLogin();
      },
      child: BlocConsumer<SignUpCubit, AuthFormState>(
        listener: (context, state) {
          if (state is AuthFormSuccess) widget.onSignedIn(state.outcome);
        },
        builder: (context, state) {
          final cubit = context.read<SignUpCubit>();
          final busy = state.isSubmitting;
          void submit() => cubit.submit(
            fullName: _name.text,
            gender: _gender,
            age: _age.text,
            email: _email.text,
            password: _password.text,
            locale: Localizations.localeOf(context).languageCode,
          );

          return AuthFormLayout(
            title: l10n.signUpTitle,
            subtitle: l10n.signUpSubtitle,
            busy: busy,
            inCard: true,
            children: [
              ProfileFields(
                nameController: _name,
                ageController: _age,
                gender: _gender,
                onGenderChanged: (gender) => setState(() => _gender = gender),
                state: state,
              ),
              const SizedBox(height: 16),
              EmailField(
                controller: _email,
                errorText: l10n.fieldErrorText(
                  state.fieldError(AuthField.email),
                ),
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _password,
                isNewPassword: true,
                errorText: l10n.fieldErrorText(
                  state.fieldError(AuthField.password),
                ),
                onSubmitted: busy ? null : (_) => submit(),
              ),
              AuthErrorText(l10n.errorText(state.formError)),
              const SizedBox(height: 24),
              AppPrimaryButton(
                label: l10n.createAccountButton,
                onPressed: busy ? null : submit,
              ),
              const OrDivider(),
              GoogleButton(
                label: l10n.signUpWithGoogle,
                onPressed: busy ? null : cubit.signInWithGoogle,
              ),
              SwitchAuthLink(
                prompt: l10n.haveAccountPrompt,
                action: l10n.goToLogin,
                onTap: widget.onGoToLogin,
              ),
            ],
          );
        },
      ),
    );
  }
}
