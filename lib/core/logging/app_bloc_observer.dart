import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

/// Writes a single log line with optional [stackTrace].
typedef AppBlocLog = void Function(String message, {StackTrace? stackTrace});

/// App-wide Bloc/Cubit observer for non-production builds.
///
/// Logs only type names and stack traces. It never logs state, event or error
/// payloads because they can contain contract or analysis text.
class AppBlocObserver extends BlocObserver {
  AppBlocObserver({AppBlocLog? log}) : _log = log ?? _defaultLog;

  final AppBlocLog _log;

  static void _defaultLog(String message, {StackTrace? stackTrace}) {
    developer.log(message, name: 'Bloc', stackTrace: stackTrace);
  }

  @override
  void onEvent(Bloc<dynamic, dynamic> bloc, Object? event) {
    super.onEvent(bloc, event);
    _log('${bloc.runtimeType} event: ${event.runtimeType}');
  }

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    _log(
      '${bloc.runtimeType}: '
      '${change.currentState.runtimeType} -> '
      '${change.nextState.runtimeType}',
    );
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    super.onError(bloc, error, stackTrace);
    _log(
      '${bloc.runtimeType} error: ${error.runtimeType}',
      stackTrace: stackTrace,
    );
  }
}
