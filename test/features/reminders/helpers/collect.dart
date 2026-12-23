import 'package:flutter_bloc/flutter_bloc.dart';

/// Runs [action] and returns every state [cubit] emitted meanwhile.
Future<List<S>> collect<S>(
  BlocBase<S> cubit,
  Future<void> Function() action,
) async {
  final states = <S>[];
  final sub = cubit.stream.listen(states.add);
  await action();
  await Future<void>.delayed(Duration.zero);
  await sub.cancel();
  return states;
}
