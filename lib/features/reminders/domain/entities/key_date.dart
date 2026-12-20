import 'package:equatable/equatable.dart';

enum KeyDateKind { renewal, notice, payment, end }

/// One suggestion from an analysis's `key_dates`.
class KeyDate extends Equatable {
  const KeyDate({required this.label, required this.date, required this.kind});

  /// Gemini free text, written in the contract's language.
  final String label;

  /// Date-only value at local midnight.
  final DateTime date;

  final KeyDateKind kind;

  @override
  List<Object?> get props => [label, date, kind];
}
