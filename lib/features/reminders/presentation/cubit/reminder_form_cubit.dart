import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/reminders/domain/entities/contract_summary.dart';
import 'package:aqdy/features/reminders/domain/entities/key_date.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/reminder_validation.dart';
import 'package:aqdy/features/reminders/domain/reminders_failure.dart';
import 'package:aqdy/features/reminders/domain/repositories/reminders_repository.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminder_form_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Drives the create/edit reminder modal.
///
/// Create starts on local today at 09:00 and loads the contracts for the
/// dropdown. Edit prefills the reminder, locks its contract and loads that
/// contract's key-date suggestions. Submits always send UTC times.
class ReminderFormCubit extends Cubit<ReminderFormState> {
  ReminderFormCubit(
    this._repository, {
    Reminder? initial,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       _original = initial,
       super(_initialState(initial, clock ?? DateTime.now));

  final RemindersRepository _repository;
  final DateTime Function() _clock;
  final Reminder? _original;

  static ReminderFormState _initialState(
    Reminder? initial,
    DateTime Function() clock,
  ) {
    if (initial != null) {
      return ReminderFormState(
        mode: ReminderFormMode.edit,
        name: initial.name,
        scheduledAt: initial.remindAt.toLocal(),
        contracts: [
          ContractSummary(chatId: initial.chatId, title: initial.chatTitle),
        ],
        selectedChatId: initial.chatId,
      );
    }
    final now = clock();
    return ReminderFormState(
      mode: ReminderFormMode.create,
      name: '',
      scheduledAt: DateTime(now.year, now.month, now.day, 9),
    );
  }

  Future<void> load() async {
    if (state.isEditing) {
      final chatId = state.selectedChatId;
      if (chatId == null || state.suggestionsLoading) return;
      await _loadSuggestions(chatId);
      return;
    }
    if (state.contractsLoading) return;
    _emit(state.copyWith(contractsLoading: true, contractsError: null));
    final result = await _repository.getContracts();
    if (isClosed) return;
    result.when(
      success: (contracts) {
        _emit(
          state.copyWith(
            contracts: contracts,
            contractsLoading: false,
            contractsError: null,
          ),
        );
      },
      failure: (failure) {
        _emit(
          state.copyWith(
            contractsLoading: false,
            contractsError: remindersErrorOf(failure),
          ),
        );
      },
    );
  }

  void nameChanged(String value) {
    _emit(state.copyWith(name: value, nameError: null, submitError: null));
  }

  Future<void> selectContract(String chatId) async {
    if (state.isEditing) return;
    _emit(
      state.copyWith(
        selectedChatId: chatId,
        contractError: null,
        submitError: null,
        suggestions: const [],
        suggestionsLoading: true,
      ),
    );
    final result = await _repository.getKeyDates(chatId);
    _applySuggestions(chatId, result);
  }

  /// Fills the name from the key date's label and the date with its day,
  /// keeping the current time of day.
  void applySuggestion(KeyDate suggestion) {
    final current = state.scheduledAt;
    final label = suggestion.label;
    final name = label.length > maxReminderNameLength
        ? label.substring(0, maxReminderNameLength)
        : label;
    _emit(
      state.copyWith(
        name: name,
        scheduledAt: DateTime(
          suggestion.date.year,
          suggestion.date.month,
          suggestion.date.day,
          current.hour,
          current.minute,
          current.second,
        ),
        nameError: null,
        dateTimeError: null,
        submitError: null,
      ),
    );
  }

  void setDate(DateTime date) {
    final current = state.scheduledAt;
    _emit(
      state.copyWith(
        scheduledAt: DateTime(
          date.year,
          date.month,
          date.day,
          current.hour,
          current.minute,
          current.second,
        ),
        dateTimeError: null,
        submitError: null,
      ),
    );
  }

  void setTime({required int hour, required int minute}) {
    final current = state.scheduledAt;
    _emit(
      state.copyWith(
        scheduledAt: DateTime(
          current.year,
          current.month,
          current.day,
          hour,
          minute,
        ),
        dateTimeError: null,
        submitError: null,
      ),
    );
  }

  Future<void> submit() async {
    if (state.submitting || state.submitted) return;
    final current = state;
    final original = _original;
    final editing = current.isEditing && original != null;

    // Editing a sent reminder's name keeps its past date-time untouched; a
    // newly picked date-time must still be in the future.
    final timeChanged =
        editing &&
        current.scheduledAt.toUtc().microsecondsSinceEpoch !=
            original.remindAt.toUtc().microsecondsSinceEpoch;
    final nextNameError = validateReminderName(current.name);
    final nextContractError = editing
        ? null
        : validateReminderContract(current.selectedChatId);
    final nextDateTimeError = (!editing || timeChanged)
        ? validateReminderDateTime(
            current.scheduledAt.toUtc(),
            _clock().toUtc(),
          )
        : null;

    if (nextNameError != null ||
        nextContractError != null ||
        nextDateTimeError != null) {
      _emit(
        current.copyWith(
          nameError: nextNameError,
          contractError: nextContractError,
          dateTimeError: nextDateTimeError,
          submitError: null,
        ),
      );
      return;
    }

    _emit(
      current.copyWith(
        nameError: null,
        contractError: null,
        dateTimeError: null,
        submitting: true,
        submitError: null,
      ),
    );

    if (editing) {
      final update = reminderUpdateFor(
        original: original,
        name: current.name,
        remindAt: current.scheduledAt,
      );
      if (update.isEmpty) {
        _emit(state.copyWith(submitting: false, submitted: true));
        return;
      }
      final result = await _repository.updateReminder(
        reminderId: original.reminderId,
        update: update,
      );
      _handleResult(result);
      return;
    }

    final result = await _repository.createReminder(
      name: current.name.trim(),
      chatId: current.selectedChatId!,
      remindAt: current.scheduledAt.toUtc(),
    );
    _handleResult(result);
  }

  Future<void> _loadSuggestions(String chatId) async {
    _emit(
      state.copyWith(
        suggestions: const [],
        suggestionsLoading: true,
        submitError: null,
      ),
    );
    final result = await _repository.getKeyDates(chatId);
    _applySuggestions(chatId, result);
  }

  void _applySuggestions(String chatId, Result<List<KeyDate>> result) {
    if (isClosed || state.selectedChatId != chatId) return;
    result.when(
      success: (dates) {
        _emit(state.copyWith(suggestions: dates, suggestionsLoading: false));
      },
      failure: (_) {
        _emit(state.copyWith(suggestions: const [], suggestionsLoading: false));
      },
    );
  }

  void _handleResult(Result<Reminder> result) {
    if (isClosed) return;
    result.when(
      success: (_) {
        _emit(
          state.copyWith(submitting: false, submitted: true, submitError: null),
        );
      },
      failure: (failure) {
        _emit(
          state.copyWith(
            submitting: false,
            submitError: remindersErrorOf(failure),
          ),
        );
      },
    );
  }

  void _emit(ReminderFormState next) {
    if (!isClosed) emit(next);
  }
}
