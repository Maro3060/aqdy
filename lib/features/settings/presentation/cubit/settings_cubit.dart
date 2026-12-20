import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/settings/domain/repositories/settings_repository.dart';
import 'package:aqdy/features/settings/domain/settings_failure.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Owns the profile shown by settings, the drawer footer and the header
/// avatar, plus the settings actions.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._repository) : super(const SettingsState());

  final SettingsRepository _repository;

  /// Bumped by [reset] so responses from an old session are ignored.
  int _sessionGeneration = 0;

  /// Bumped by [load] so a stale GET cannot overwrite a newer load.
  int _loadGeneration = 0;

  /// The running action, if any; [load] waits for it before re-reading.
  Future<bool>? _pendingAction;

  /// Loads the profile when it has not been requested yet.
  Future<void> loadIfNeeded() async {
    if (state.status == SettingsStatus.initial) await load();
  }

  /// `GET /v1/me`.
  Future<void> load() async {
    final session = _sessionGeneration;
    final pending = _pendingAction;
    if (pending != null) {
      await pending;
      if (isClosed || session != _sessionGeneration) return;
    }
    final load = ++_loadGeneration;
    emit(state.copyWith(status: SettingsStatus.loading, clearLoadError: true));
    final result = await _repository.getProfile();
    if (isClosed || session != _sessionGeneration || load != _loadGeneration) {
      return;
    }
    switch (result) {
      case Success(:final value):
        emit(
          state.copyWith(
            status: SettingsStatus.loaded,
            profile: value,
            clearLoadError: true,
          ),
        );
      case ResultFailure(:final failure):
        emit(
          state.copyWith(
            status: SettingsStatus.failure,
            loadError: settingsErrorCodeOf(failure),
          ),
        );
    }
  }

  Future<void> retry() => load();

  /// Clears the profile and errors back to the initial state (auth changed).
  void reset() {
    _sessionGeneration++;
    _loadGeneration++;
    _pendingAction = null;
    if (state != const SettingsState()) emit(const SettingsState());
  }

  /// Sends the chosen locale through `PUT /v1/me`; the caller switches the
  /// app locale immediately.
  Future<bool> updateLocale(String locale) {
    if (state.isBusy) return Future.value(false);
    return _trackAction(_performUpdateLocale(locale));
  }

  Future<bool> _performUpdateLocale(String locale) async {
    final session = _sessionGeneration;
    emit(
      state.copyWith(
        busyAction: SettingsAction.updateLocale,
        clearActionError: true,
      ),
    );
    final result = await _repository.updateLocale(locale);
    if (isClosed || session != _sessionGeneration) return false;
    switch (result) {
      case Success(:final value):
        emit(state.copyWith(profile: value, clearBusyAction: true));
        return true;
      case ResultFailure(:final failure):
        emit(
          state.copyWith(
            actionError: settingsErrorCodeOf(failure),
            clearBusyAction: true,
          ),
        );
        return false;
    }
  }

  /// `DELETE /v1/me`, then deletes the Firebase account.
  Future<bool> deleteAccount() {
    if (state.isBusy) return Future.value(false);
    return _trackAction(_performDeleteAccount());
  }

  Future<bool> _performDeleteAccount() async {
    final session = _sessionGeneration;
    emit(
      state.copyWith(
        busyAction: SettingsAction.deleteAccount,
        clearActionError: true,
      ),
    );
    final result = await _repository.deleteAccount();
    if (isClosed || session != _sessionGeneration) return false;
    return _finishAction(result, onSuccess: reset);
  }

  /// Firebase sign-out.
  Future<bool> signOut() {
    if (state.isBusy) return Future.value(false);
    return _trackAction(_performSignOut());
  }

  Future<bool> _performSignOut() async {
    final session = _sessionGeneration;
    emit(
      state.copyWith(
        busyAction: SettingsAction.signOut,
        clearActionError: true,
      ),
    );
    final result = await _repository.signOut();
    if (isClosed || session != _sessionGeneration) return false;
    return _finishAction(result, onSuccess: reset);
  }

  Future<bool> _trackAction(Future<bool> future) {
    _pendingAction = future;
    return _awaitAction(future);
  }

  Future<bool> _awaitAction(Future<bool> future) async {
    try {
      return await future;
    } finally {
      if (identical(_pendingAction, future)) _pendingAction = null;
    }
  }

  bool _finishAction(
    Result<Object?> result, {
    required void Function() onSuccess,
  }) {
    switch (result) {
      case Success():
        onSuccess();
        return true;
      case ResultFailure(:final failure):
        emit(
          state.copyWith(
            actionError: settingsErrorCodeOf(failure),
            clearBusyAction: true,
          ),
        );
        return false;
    }
  }

  /// Dismisses the current action error after the screen shows it.
  void clearActionError() {
    if (state.actionError != null) {
      emit(state.copyWith(clearActionError: true));
    }
  }
}
