import 'package:aqdy/features/reminders/domain/entities/contract_summary.dart';
import 'package:aqdy/features/reminders/domain/entities/key_date.dart';
import 'package:aqdy/features/reminders/domain/reminder_validation.dart';
import 'package:aqdy/features/reminders/domain/reminders_failure.dart';
import 'package:equatable/equatable.dart';

enum ReminderFormMode { create, edit }

const Object _unset = Object();

/// State of the create/edit reminder modal.
class ReminderFormState extends Equatable {
  const ReminderFormState({
    required this.mode,
    required this.name,
    required this.scheduledAt,
    this.contracts = const [],
    this.contractsLoading = false,
    this.contractsError,
    this.selectedChatId,
    this.suggestions = const [],
    this.suggestionsLoading = false,
    this.nameError,
    this.contractError,
    this.dateTimeError,
    this.submitting = false,
    this.submitError,
    this.submitted = false,
  });

  final ReminderFormMode mode;
  final String name;

  /// Local date and time the reminder is due at.
  final DateTime scheduledAt;

  /// Dropdown choices in create mode; the locked contract in edit mode.
  final List<ContractSummary> contracts;
  final bool contractsLoading;
  final RemindersError? contractsError;
  final String? selectedChatId;
  final List<KeyDate> suggestions;
  final bool suggestionsLoading;
  final ReminderNameError? nameError;
  final ReminderContractError? contractError;
  final ReminderDateTimeError? dateTimeError;
  final bool submitting;
  final RemindersError? submitError;

  /// True once the reminder was created or saved; the modal closes on it.
  final bool submitted;

  bool get isEditing => mode == ReminderFormMode.edit;

  /// Title of the selected contract, if it is one of [contracts].
  String? get selectedContractTitle {
    for (final contract in contracts) {
      if (contract.chatId == selectedChatId) return contract.title;
    }
    return null;
  }

  ReminderFormState copyWith({
    ReminderFormMode? mode,
    String? name,
    DateTime? scheduledAt,
    List<ContractSummary>? contracts,
    bool? contractsLoading,
    Object? contractsError = _unset,
    Object? selectedChatId = _unset,
    List<KeyDate>? suggestions,
    bool? suggestionsLoading,
    Object? nameError = _unset,
    Object? contractError = _unset,
    Object? dateTimeError = _unset,
    bool? submitting,
    Object? submitError = _unset,
    bool? submitted,
  }) => ReminderFormState(
    mode: mode ?? this.mode,
    name: name ?? this.name,
    scheduledAt: scheduledAt ?? this.scheduledAt,
    contracts: contracts ?? this.contracts,
    contractsLoading: contractsLoading ?? this.contractsLoading,
    contractsError: identical(contractsError, _unset)
        ? this.contractsError
        : contractsError as RemindersError?,
    selectedChatId: identical(selectedChatId, _unset)
        ? this.selectedChatId
        : selectedChatId as String?,
    suggestions: suggestions ?? this.suggestions,
    suggestionsLoading: suggestionsLoading ?? this.suggestionsLoading,
    nameError: identical(nameError, _unset)
        ? this.nameError
        : nameError as ReminderNameError?,
    contractError: identical(contractError, _unset)
        ? this.contractError
        : contractError as ReminderContractError?,
    dateTimeError: identical(dateTimeError, _unset)
        ? this.dateTimeError
        : dateTimeError as ReminderDateTimeError?,
    submitting: submitting ?? this.submitting,
    submitError: identical(submitError, _unset)
        ? this.submitError
        : submitError as RemindersError?,
    submitted: submitted ?? this.submitted,
  );

  @override
  List<Object?> get props => [
    mode,
    name,
    scheduledAt,
    contracts,
    contractsLoading,
    contractsError,
    selectedChatId,
    suggestions,
    suggestionsLoading,
    nameError,
    contractError,
    dateTimeError,
    submitting,
    submitError,
    submitted,
  ];
}
