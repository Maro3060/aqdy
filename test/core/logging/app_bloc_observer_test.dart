import 'package:aqdy/core/logging/app_bloc_observer.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _LogEntry = ({String message, StackTrace? stackTrace});

void main() {
  late List<_LogEntry> entries;
  late BlocObserver previousObserver;

  setUp(() {
    entries = [];
    previousObserver = Bloc.observer;
    Bloc.observer = AppBlocObserver(
      log: (message, {stackTrace}) =>
          entries.add((message: message, stackTrace: stackTrace)),
    );
  });

  tearDown(() {
    Bloc.observer = previousObserver;
  });

  test(
    'logs the bloc type and event type name without the event payload',
    () async {
      final bloc = _SecretBloc();
      addTearDown(bloc.close);

      bloc.add(const _SecretEvent('secret-event'));
      await pumpEventQueue();

      expect(
        entries.map((entry) => entry.message),
        contains('_SecretBloc event: _SecretEvent'),
      );
      expect(
        entries.map((entry) => entry.message).join('\n'),
        isNot(contains('secret-event')),
      );
    },
  );

  test('logs the cubit type and state type names without payloads', () async {
    final cubit = _SecretCubit();
    addTearDown(cubit.close);

    cubit.emitState(const _SecretState('secret-state'));
    await pumpEventQueue();

    final messages = entries.map((entry) => entry.message).toList();
    expect(messages, contains('_SecretCubit: _SecretState -> _SecretState'));
    expect(messages.join('\n'), isNot(contains('secret-state')));
  });

  test(
    'logs the error type and stack trace without the error message',
    () async {
      final cubit = _SecretCubit();
      addTearDown(cubit.close);
      final stackTrace = StackTrace.current;

      cubit.fail(StateError('secret-error-text'), stackTrace);
      await pumpEventQueue();

      expect(entries, hasLength(1));
      expect(entries.single.message, '_SecretCubit error: StateError');
      expect(entries.single.stackTrace, same(stackTrace));
      expect(entries.single.message, isNot(contains('secret-error-text')));
    },
  );

  test('never logs event, state or error payload text', () async {
    final bloc = _SecretBloc();
    addTearDown(bloc.close);
    final cubit = _SecretCubit();
    addTearDown(cubit.close);

    bloc.add(const _SecretEvent('event-secret'));
    cubit.emitState(const _SecretState('state-secret'));
    cubit.fail(Exception('error-secret'), StackTrace.current);
    await pumpEventQueue();

    final combined = entries.map((entry) => entry.message).join('\n');
    expect(combined, isNot(contains('event-secret')));
    expect(combined, isNot(contains('state-secret')));
    expect(combined, isNot(contains('error-secret')));
  });
}

class _SecretState {
  const _SecretState(this.text);

  final String text;

  @override
  String toString() => 'secret-state:$text';
}

class _SecretEvent {
  const _SecretEvent(this.text);

  final String text;

  @override
  String toString() => 'secret-event:$text';
}

class _SecretCubit extends Cubit<_SecretState> {
  _SecretCubit() : super(const _SecretState('initial'));

  void emitState(_SecretState state) => emit(state);

  void fail(Object error, StackTrace stackTrace) => addError(error, stackTrace);
}

class _SecretBloc extends Bloc<_SecretEvent, _SecretState> {
  _SecretBloc() : super(const _SecretState('initial')) {
    on<_SecretEvent>(
      (event, emit) => emit(_SecretState('handled:${event.text}')),
    );
  }
}
