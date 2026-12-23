import 'package:aqdy/features/reminders/l10n/generated/reminders_l10n_extension.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminder_form_cubit.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminder_form_state.dart';
import 'package:aqdy/features/reminders/presentation/widgets/reminder_messages.dart';
import 'package:aqdy/shared/widgets/app_primary_button.dart';
import 'package:aqdy/shared/widgets/app_text_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the create/edit reminder modal. Returns true when the reminder was
/// created or saved; false when it was cancelled or closed.
Future<bool> showReminderFormSheet(
  BuildContext context, {
  required ReminderFormCubit cubit,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: BlocBuilder<ReminderFormCubit, ReminderFormState>(
        buildWhen: (previous, current) =>
            previous.submitting != current.submitting,
        builder: (context, state) => PopScope(
          canPop: !state.submitting,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              const ReminderFormSheet(),
              if (state.submitting)
                const Positioned.fill(child: _SubmittingShield()),
            ],
          ),
        ),
      ),
    ),
  );
  return saved ?? false;
}

/// Swallows taps and drags on the sheet while a submit is in flight, so the
/// modal cannot be dismissed before the list reload after a successful save.
class _SubmittingShield extends StatelessWidget {
  const _SubmittingShield();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) {},
      onVerticalDragUpdate: (_) {},
      child: const SizedBox.expand(),
    );
  }
}

/// The body of the create/edit reminder modal. Expects a
/// [ReminderFormCubit] above it (provided by [showReminderFormSheet]).
class ReminderFormSheet extends StatefulWidget {
  const ReminderFormSheet({super.key});

  @override
  State<ReminderFormSheet> createState() => _ReminderFormSheetState();
}

class _ReminderFormSheetState extends State<ReminderFormSheet> {
  late final TextEditingController _nameController;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<ReminderFormCubit>();
    _nameController = TextEditingController(text: cubit.state.name);
    cubit.load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(ReminderFormCubit cubit, DateTime current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) cubit.setDate(picked);
  }

  Future<void> _pickTime(ReminderFormCubit cubit, DateTime current) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (picked != null && mounted) {
      cubit.setTime(hour: picked.hour, minute: picked.minute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.remindersL10n;
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 24),
            child: BlocConsumer<ReminderFormCubit, ReminderFormState>(
              listener: (context, state) {
                if (_nameController.text != state.name) {
                  _nameController.value = TextEditingValue(
                    text: state.name,
                    selection: TextSelection.collapsed(
                      offset: state.name.length,
                    ),
                  );
                }
                if (state.submitted && !_closing) {
                  _closing = true;
                  Navigator.of(context).pop(true);
                }
              },
              builder: (context, state) {
                final cubit = context.read<ReminderFormCubit>();
                final isEditing = state.isEditing;
                final dateError = reminderDateTimeErrorText(
                  l10n,
                  state.dateTimeError,
                );
                final submitError = state.submitError == null
                    ? null
                    : reminderErrorText(l10n, state.submitError!);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isEditing
                                ? l10n.editReminderTitle
                                : l10n.newReminderTitle,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.closeTooltip,
                          onPressed: state.submitting
                              ? null
                              : () => Navigator.of(context).pop(false),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _FormLabel(l10n.reminderNameLabel),
                    AppTextField(
                      key: const Key('reminder-name-field'),
                      controller: _nameController,
                      hintText: l10n.reminderNameHint,
                      errorText: reminderNameErrorText(l10n, state.nameError),
                      textInputAction: TextInputAction.next,
                      onChanged: cubit.nameChanged,
                    ),
                    const SizedBox(height: 16),
                    _FormLabel(l10n.selectContractLabel),
                    if (isEditing)
                      _LockedContractField(
                        title:
                            state.selectedContractTitle?.trim().isNotEmpty ==
                                true
                            ? state.selectedContractTitle!
                            : l10n.untitledContract,
                      )
                    else
                      _ContractField(state: state),
                    if (state.suggestionsLoading)
                      const Padding(
                        padding: EdgeInsetsDirectional.only(top: 10),
                        child: LinearProgressIndicator(),
                      )
                    else if (state.suggestions.isNotEmpty)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: 10),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (
                              var index = 0;
                              index < state.suggestions.length;
                              index++
                            )
                              ActionChip(
                                key: ValueKey(
                                  'suggestion-$index-${state.suggestions[index].label}',
                                ),
                                label: Text(state.suggestions[index].label),
                                onPressed: state.submitting
                                    ? null
                                    : () => cubit.applySuggestion(
                                        state.suggestions[index],
                                      ),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _PickerField(
                            key: const Key('date-field'),
                            label: l10n.dateLabel,
                            value: DateFormat.yMMMd(locale)
                                .format(state.scheduledAt),
                            icon: Icons.calendar_today_outlined,
                            onTap: state.submitting
                                ? null
                                : () => _pickDate(cubit, state.scheduledAt),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _PickerField(
                            key: const Key('time-field'),
                            label: l10n.timeLabel,
                            value: DateFormat.jm(locale)
                                .format(state.scheduledAt),
                            icon: Icons.access_time,
                            onTap: state.submitting
                                ? null
                                : () => _pickTime(cubit, state.scheduledAt),
                          ),
                        ),
                      ],
                    ),
                    if (dateError != null)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: 8),
                        child: Text(
                          dateError,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.error,
                          ),
                        ),
                      ),
                    if (submitError != null)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: 12),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            submitError,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.error,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    AppPrimaryButton(
                      key: const Key('reminder-form-submit'),
                      label: isEditing
                          ? l10n.saveButton
                          : l10n.createReminderButton,
                      onPressed: state.submitting ? null : cubit.submit,
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: state.submitting
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: Text(l10n.cancelButton),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _FormLabel extends StatelessWidget {
  const _FormLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 8),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _ContractField extends StatelessWidget {
  const _ContractField({required this.state});

  final ReminderFormState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.remindersL10n;
    final cubit = context.read<ReminderFormCubit>();

    if (state.contractsLoading && state.contracts.isEmpty) {
      return _DisabledBox(
        child: Text(
          l10n.contractLoading,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      );
    }

    if (state.contractsError != null && state.contracts.isEmpty) {
      return Row(
        children: [
          Expanded(
            child: Text(
              l10n.contractsLoadError,
              style: theme.textTheme.bodyMedium?.copyWith(color: colors.error),
            ),
          ),
          TextButton(
            onPressed: state.submitting ? null : cubit.load,
            child: Text(l10n.retryButton),
          ),
        ],
      );
    }

    final selected =
        state.contracts.any(
          (contract) => contract.chatId == state.selectedChatId,
        )
        ? state.selectedChatId
        : null;
    final contractError = reminderContractErrorText(l10n, state.contractError);
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: colors.outlineVariant),
    );

    return InputDecorator(
      decoration: InputDecoration(
        filled: true,
        fillColor: colors.surfaceContainerLow,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: 16,
          vertical: 4,
        ),
        errorText: contractError,
        border: shape,
        enabledBorder: shape,
        errorBorder: shape.copyWith(
          borderSide: BorderSide(color: colors.error),
        ),
        focusedBorder: shape.copyWith(
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        focusedErrorBorder: shape.copyWith(
          borderSide: BorderSide(color: colors.error, width: 1.5),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          key: const Key('contract-dropdown'),
          isExpanded: true,
          value: selected,
          hint: Text(
            l10n.contractHint,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          icon: Icon(Icons.expand_more, color: colors.onSurfaceVariant),
          style: theme.textTheme.bodyLarge?.copyWith(color: colors.onSurface),
          items: [
            for (final contract in state.contracts)
              DropdownMenuItem(
                value: contract.chatId,
                child: Text(
                  contract.title?.trim().isNotEmpty == true
                      ? contract.title!
                      : l10n.untitledContract,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: state.submitting
              ? null
              : (chatId) {
                  if (chatId != null) cubit.selectContract(chatId);
                },
        ),
      ),
    );
  }
}

class _LockedContractField extends StatelessWidget {
  const _LockedContractField({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: colors.outlineVariant),
    );
    return InputDecorator(
      key: const Key('contract-locked-field'),
      decoration: InputDecoration(
        enabled: false,
        filled: true,
        fillColor: colors.surfaceContainerHighest,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: shape,
        disabledBorder: shape,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          Icon(Icons.lock_outline, size: 18, color: colors.onSurfaceVariant),
        ],
      ),
    );
  }
}

class _DisabledBox extends StatelessWidget {
  const _DisabledBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: child,
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final enabled = onTap != null;
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: colors.outlineVariant),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: InputDecorator(
          isEmpty: false,
          decoration: InputDecoration(
            labelText: label,
            filled: true,
            fillColor: enabled
                ? colors.surfaceContainerLow
                : colors.surfaceContainerHighest,
            contentPadding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            border: shape,
            enabledBorder: shape,
            disabledBorder: shape,
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: colors.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
