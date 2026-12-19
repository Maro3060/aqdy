import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:equatable/equatable.dart';

/// Active history query: search text plus the chips (`docs/api-contract.md`).
///
/// Lists are kept sorted and unique by the cubit so state equality is stable.
class HistoryFilter extends Equatable {
  const HistoryFilter({
    this.query = '',
    this.risks = const [],
    this.types = const [],
    this.from,
    this.to,
  });

  final String query;
  final List<HistoryRisk> risks;
  final List<HistoryContractType> types;

  /// Inclusive UTC calendar day, or null when no date filter is set.
  final DateTime? from;

  /// Inclusive UTC calendar day, or null when no date filter is set.
  final DateTime? to;

  bool get hasDateRange => from != null && to != null;

  bool get isEmpty =>
      query.isEmpty && risks.isEmpty && types.isEmpty && !hasDateRange;

  HistoryFilter copyWith({
    String? query,
    List<HistoryRisk>? risks,
    List<HistoryContractType>? types,
    DateTime? from,
    DateTime? to,
    bool clearDate = false,
  }) {
    return HistoryFilter(
      query: query ?? this.query,
      risks: risks ?? this.risks,
      types: types ?? this.types,
      from: clearDate ? null : (from ?? this.from),
      to: clearDate ? null : (to ?? this.to),
    );
  }

  @override
  List<Object?> get props => [query, risks, types, from, to];
}
