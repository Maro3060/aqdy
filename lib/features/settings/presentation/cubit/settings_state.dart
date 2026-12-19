import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';
import 'package:aqdy/features/settings/domain/settings_failure.dart';
import 'package:equatable/equatable.dart';

enum SettingsStatus { initial, loading, loaded, failure }

/// An async action the settings screen can be busy with.
enum SettingsAction { updateLocale, deleteAccount, signOut }

class SettingsState extends Equatable {
  const SettingsState({
    this.status = SettingsStatus.initial,
    this.profile,
    this.loadError,
    this.actionError,
    this.busyAction,
  });

  final SettingsStatus status;
  final SettingsProfile? profile;

  /// Why loading the profile failed, when [status] is failure.
  final SettingsErrorCode? loadError;

  /// Why the last update/delete/sign-out failed, cleared on the next action.
  final SettingsErrorCode? actionError;

  /// The action currently running, or null.
  final SettingsAction? busyAction;

  bool get isBusy => busyAction != null;

  SettingsState copyWith({
    SettingsStatus? status,
    SettingsProfile? profile,
    bool clearProfile = false,
    SettingsErrorCode? loadError,
    bool clearLoadError = false,
    SettingsErrorCode? actionError,
    bool clearActionError = false,
    SettingsAction? busyAction,
    bool clearBusyAction = false,
  }) => SettingsState(
    status: status ?? this.status,
    profile: clearProfile ? null : profile ?? this.profile,
    loadError: clearLoadError ? null : loadError ?? this.loadError,
    actionError: clearActionError ? null : actionError ?? this.actionError,
    busyAction: clearBusyAction ? null : busyAction ?? this.busyAction,
  );

  @override
  List<Object?> get props => [
    status,
    profile,
    loadError,
    actionError,
    busyAction,
  ];
}
