import 'package:aqdy/features/auth/l10n/generated/auth_l10n_extension.dart';
import 'package:aqdy/features/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_form_layout.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_messages.dart';
import 'package:aqdy/shared/widgets/app_primary_button.dart';
import 'package:aqdy/shared/widgets/app_text_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the "Forgot password?" sheet on the page's [PasswordResetCubit].
/// Returns true once the reset email was requested.
Future<bool> showPasswordResetSheet(
  BuildContext context, {
  required String initialEmail,
}) async {
  final cubit = context.read<PasswordResetCubit>()..reset();
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _PasswordResetSheet(initialEmail: initialEmail),
    ),
  );
  return sent ?? false;
}

class _PasswordResetSheet extends StatefulWidget {
  const _PasswordResetSheet({required this.initialEmail});

  final String initialEmail;

  @override
  State<_PasswordResetSheet> createState() => _PasswordResetSheetState();
}

class _PasswordResetSheetState extends State<_PasswordResetSheet> {
  late final _email = TextEditingController(text: widget.initialEmail);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n;
    final theme = Theme.of(context);
    return BlocConsumer<PasswordResetCubit, PasswordResetState>(
      listener: (context, state) {
        if (state is PasswordResetSent) Navigator.of(context).pop(true);
      },
      builder: (context, state) {
        final sending = state is PasswordResetSending;
        final (emailError, error) = switch (state) {
          PasswordResetFailure(:final emailError, :final error) => (
            l10n.fieldErrorText(emailError),
            l10n.errorText(error),
          ),
          _ => (null, null),
        };
        void send() => context.read<PasswordResetCubit>().send(_email.text);

        return Padding(
          padding: EdgeInsetsDirectional.only(
            start: 24,
            end: 24,
            bottom: 24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.resetPasswordTitle, style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                l10n.resetPasswordBody,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              LabeledField(
                label: l10n.emailLabel,
                child: AppTextField(
                  controller: _email,
                  hintText: l10n.emailHint,
                  leadingIcon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.send,
                  autofillHints: const [AutofillHints.email],
                  errorText: emailError,
                  onSubmitted: sending ? null : (_) => send(),
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              AppPrimaryButton(
                label: l10n.sendResetLink,
                onPressed: sending ? null : send,
              ),
            ],
          ),
        );
      },
    );
  }
}
