import 'package:aqdy/core/l10n/generated/shared_l10n_extension.dart';
import 'package:aqdy/features/auth/l10n/generated/auth_l10n_extension.dart';
import 'package:aqdy/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:aqdy/features/auth/presentation/widgets/auth_messages.dart';
import 'package:aqdy/shared/widgets/app_header.dart';
import 'package:material_ui/material_ui.dart';

/// The auth screens' frame: the shared header with the language pill, the
/// logo block, a heading, then [children], optionally inside an [AuthCard].
class AuthFormLayout extends StatelessWidget {
  const AuthFormLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.busy,
    required this.children,
    this.inCard = false,
  });

  final String title;
  final String subtitle;

  /// Shows a thin progress bar under the header while a request runs.
  final bool busy;
  final List<Widget> children;

  /// Sign up and complete profile hold their form in one card.
  final bool inCard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    return Scaffold(
      appBar: const AppHeader(),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            SizedBox(
              height: 4,
              child: busy ? const LinearProgressIndicator() : null,
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 32),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _BrandBlock(),
                          const SizedBox(height: 24),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 24),
                          if (inCard) AuthCard(child: form) else form,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Logo tile, app name and the Arabic brand line.
class _BrandBlock extends StatelessWidget {
  const _BrandBlock();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colors.outlineVariant),
            boxShadow: [
              BoxShadow(
                color: colors.primary.withValues(alpha: 0.12),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Icon(Icons.gavel_rounded, size: 36, color: colors.primary),
        ),
        const SizedBox(height: 12),
        Text(
          context.sharedL10n.appTitle,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          context.authL10n.brandTagline,
          textDirection: TextDirection.rtl,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Outlined card that holds the sign-up and complete-profile forms.
class AuthCard extends StatelessWidget {
  const AuthCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(20),
        child: child,
      ),
    );
  }
}

/// A field with its [label] above it.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

/// The form-level error of [state], if any (field errors show on the fields).
class AuthErrorText extends StatelessWidget {
  const AuthErrorText({super.key, required this.state});

  final AuthFormState state;

  @override
  Widget build(BuildContext context) {
    final text = switch (state) {
      AuthFormFailure(:final error) => context.authL10n.errorText(error),
      _ => null,
    };
    if (text == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 16),
      child: Semantics(
        liveRegion: true,
        child: Text(
          text,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
      ),
    );
  }
}

/// "or" between the email form and the Google button.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 20),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
            child: Text(
              context.authL10n.orDivider,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                letterSpacing: 1,
              ),
            ),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}

/// Outlined full-width stadium button for Google sign-in. Shows a plain "G"
/// until a shared Google mark asset exists (proposal 5 in the task file).
class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: ExcludeSemantics(
          child: Text(
            'G',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: colors.primary,
            ),
          ),
        ),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          foregroundColor: colors.onSurface,
          backgroundColor: colors.surfaceContainerLowest,
          side: BorderSide(color: colors.outlineVariant),
          textStyle: theme.textTheme.titleSmall,
        ),
      ),
    );
  }
}

/// "Don't have an account? Sign up" and its reverse.
class SwitchAuthLink extends StatelessWidget {
  const SwitchAuthLink({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
  });

  final String prompt;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 24),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(prompt, style: Theme.of(context).textTheme.bodyMedium),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              textStyle: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            child: Text(action),
          ),
        ],
      ),
    );
  }
}
