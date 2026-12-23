import 'package:aqdy/core/l10n/generated/shared_l10n_extension.dart';
import 'package:material_ui/material_ui.dart';

/// Floating chat composer.
///
/// Layout: send button, microphone, borderless text field, attach button — all
/// inside one elevated pill. Colors come from [Theme]; every visible string
/// comes from the caller so the widget stays localization-agnostic.
///
/// Placement matters: keep this inside the `Scaffold.body` (for example as the
/// last child of a `Column`, with the message list in an `Expanded` above it).
/// A widget passed to `Scaffold.bottomNavigationBar` is pinned to the bottom of
/// the screen and is covered by the on-screen keyboard, whereas the body is
/// resized above [MediaQuery.viewInsets] while the field is focused.
class AppChatInputBar extends StatelessWidget {
  const AppChatInputBar({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onSend,
    required this.onAttach,
    this.onMic,
    this.sendTooltip,
    this.attachTooltip,
    this.micTooltip,
    this.minLines = 1,
    this.maxLines = 5,
    this.enabled = true,
    this.canSend,
  });

  final TextEditingController controller;

  /// Placeholder shown while the field is empty.
  final String hintText;

  final VoidCallback onSend;
  final VoidCallback onAttach;

  /// Omitted when voice input is not available.
  final VoidCallback? onMic;

  final String? sendTooltip;
  final String? attachTooltip;
  final String? micTooltip;

  final int minLines;
  final int maxLines;
  final bool enabled;

  /// Whether the send action is available.
  ///
  /// Defaults to `null`, meaning the button enables itself as soon as the field
  /// holds at least one non-whitespace character, and disables again when the
  /// field is empty. Pass an explicit value to also block sending for other
  /// reasons (for example while a reply is still streaming).
  final bool? canSend;

  bool _resolveCanSend(TextEditingValue value) =>
      enabled && (canSend ?? value.text.trim().isNotEmpty);

  Widget _buildSendButton(
    BuildContext context,
    ColorScheme colors,
    bool isSendEnabled,
  ) {
    final label = sendTooltip ?? context.sharedL10n.sendMessageLabel;
    return Semantics(
      button: true,
      enabled: isSendEnabled,
      label: label,
      child: Material(
        color: isSendEnabled ? colors.primary : colors.surfaceContainerHighest,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: isSendEnabled ? onSend : null,
          child: Tooltip(
            message: label,
            excludeFromSemantics: true,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.arrow_upward,
                size: 22,
                color: isSendEnabled
                    ? colors.onPrimary
                    : colors.onSurfaceVariant.withValues(alpha: 0.38),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) =>
                _buildSendButton(context, colors, _resolveCanSend(value)),
          ),
          if (onMic != null)
            IconButton(
              onPressed: enabled ? onMic : null,
              tooltip: micTooltip ?? context.sharedL10n.voiceInputLabel,
              icon: const Icon(Icons.mic_none, size: 22),
              color: colors.onSurfaceVariant,
              padding: EdgeInsets.zero,
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(4, 6, 4, 6),
              child: TextField(
                controller: controller,
                enabled: enabled,
                minLines: minLines,
                maxLines: maxLines,
                textInputAction: TextInputAction.newline,
                keyboardType: TextInputType.multiline,
                style: theme.textTheme.bodyMedium,
                decoration: InputDecoration(
                  hintText: hintText,
                  // The app theme fills inputs; the composer pill itself is the
                  // background, so the inner field must stay unfilled.
                  filled: false,
                  hintStyle: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  contentPadding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 4,
                    vertical: 8,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: enabled ? onAttach : null,
            tooltip: attachTooltip ?? context.sharedL10n.attachFileLabel,
            icon: const Icon(Icons.attach_file, size: 20),
            style: IconButton.styleFrom(
              foregroundColor: colors.onSurfaceVariant,
              side: BorderSide(color: colors.outlineVariant),
              fixedSize: const Size(40, 40),
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}
