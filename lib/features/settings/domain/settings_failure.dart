import 'package:aqdy/core/error/failures.dart';

enum SettingsErrorCode { reauthRequired, network, unknown }

/// A settings action failure. The message is only the code name: it never
/// carries contract text, emails or Firebase's own message.
final class SettingsFailure extends Failure {
  const SettingsFailure(this.code) : super('settings');

  final SettingsErrorCode code;

  @override
  List<Object?> get props => [code];
}

/// The code to show for any failure: settings codes as they are, a lost
/// connection as [SettingsErrorCode.network], everything else as unknown.
SettingsErrorCode settingsErrorCodeOf(Failure failure) => switch (failure) {
  SettingsFailure(:final code) => code,
  NetworkFailure() => SettingsErrorCode.network,
  _ => SettingsErrorCode.unknown,
};
