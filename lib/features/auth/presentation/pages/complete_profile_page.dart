import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/l10n/generated/auth_l10n_extension.dart';
import 'package:aqdy/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:aqdy/features/auth/presentation/cubit/complete_profile_cubit.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_messages.dart';
import 'package:aqdy/features/auth/presentation/widgets/profile_fields.dart';
import 'package:aqdy/shared/widgets/app_primary_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for the profile fields a first Google sign-in left empty.
/// Needs a [CompleteProfileCubit].
class CompleteProfilePage extends StatefulWidget {
  const CompleteProfilePage({
    super.key,
    this.initialName,
    required this.onDone,
  });

  /// Prefilled from the Google account.
  final String? initialName;
  final ValueChanged<SignInOutcome> onDone;

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  late final _name = TextEditingController(text: widget.initialName);
  final _age = TextEditingController();
  Gender? _gender;

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n;
    return BlocConsumer<CompleteProfileCubit, AuthFormState>(
      listener: (context, state) {
        if (state is AuthFormSuccess) widget.onDone(state.outcome);
      },
      builder: (context, state) {
        final busy = state.isSubmitting;
        return AuthFormLayout(
          title: l10n.completeProfileTitle,
          subtitle: l10n.completeProfileSubtitle,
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
            AuthErrorText(l10n.errorText(state.formError)),
            const SizedBox(height: 24),
            AppPrimaryButton(
              label: l10n.completeProfileButton,
              onPressed: busy
                  ? null
                  : () => context.read<CompleteProfileCubit>().submit(
                      fullName: _name.text,
                      gender: _gender,
                      age: _age.text,
                      locale: Localizations.localeOf(context).languageCode,
                    ),
            ),
          ],
        );
      },
    );
  }
}
