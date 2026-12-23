import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

enum ConnectionStatus { online, offline, serverDown }

/// Whether the app can reach its server, for the app-wide banner.
///
/// [check] runs at startup, when the app is resumed and after a failed request
/// (`ConnectionInterceptor`). While the server is unreachable it runs again
/// every [recheckEvery], so the banner goes away by itself.
class ConnectionCubit extends Cubit<ConnectionStatus> {
  ConnectionCubit({
    required this.isServerUp,
    required this.hasInternet,
    this.recheckEvery = const Duration(seconds: 10),
  }) : super(ConnectionStatus.online);

  /// Whether the server answers its health check. Must not throw.
  final Future<bool> Function() isServerUp;

  /// Asked only when the server does not answer. Must not throw.
  final Future<bool> Function() hasInternet;

  final Duration recheckEvery;

  Future<void>? _running;
  Timer? _timer;

  /// Calls made while a check is running share its result.
  Future<void> check() =>
      _running ??= _check().whenComplete(() => _running = null);

  Future<void> _check() async {
    _timer?.cancel();
    final status = await isServerUp()
        ? ConnectionStatus.online
        : await hasInternet()
        ? ConnectionStatus.serverDown
        : ConnectionStatus.offline;
    if (isClosed) return;
    emit(status);
    if (status != ConnectionStatus.online) {
      _timer = Timer(recheckEvery, check);
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
