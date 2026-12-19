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

  /// Bumped by [reset] and [load] so a stale response cannot overwrite newer
  /// state (for example a profile arriving after sign-out).
  int _generation = 0;

  /// Loads the profile when it has not been requested yet.
  Future<void> loadIfNeeded() async {
    if (state.status == SettingsStatus.initial) await load();
  }

  /// `GET /v1/me`.
  Future<void> load() async {
    final generation = ++_generation;
    emit(
      state.copyWith(
        status: SettingsStatus.loading,
        clearLoadError: true,
        clearActionError: true,
      ),
    );
    final result = await _repository.getProfile();
    if (isClosed || generation != _generation) return;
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
    _generation++;
    if (state != const SettingsState()) emit(const SettingsState());
  }

  /// Sends the chosen locale through `PUT /v1/me`; the caller switches the
  /// app locale immediately.
  Future<bool> updateLocale(String locale) async {
    if (state.isBusy) return false;
    final generation = _generation;
    emit(
      state.copyWith(
        busyAction: SettingsAction.updateLocale,
        clearActionError: true,
      ),
    );
    final result = await _repository.updateLocale(locale);
    if (isClosed || generation != _generation) return false;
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
  Future<bool> deleteAccount() async {
    if (state.isBusy) return false;
    final generation = _generation;
    emit(
      state.copyWith(
        busyAction: SettingsAction.deleteAccount,
        clearActionError: true,
      ),
    );
    final result = await _repository.deleteAccount();
    if (isClosed || generation != _generation) return false;
    return _finishAction(result, onSuccess: reset);
  }

  /// Firebase sign-out.
  Future<bool> signOut() async {
    if (state.isBusy) return false;
    final generation = _generation;
    emit(
      state.copyWith(
        busyAction: SettingsAction.signOut,
        clearActionError: true,
      ),
    );
    final result = await _repository.signOut();
    if (isClosed || generation != _generation) return false;
    return _finishAction(result, onSuccess: reset);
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
