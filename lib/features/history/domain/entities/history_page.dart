import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:equatable/equatable.dart';

/// One page of `GET /v1/chats` (`docs/api-contract.md`).
class HistoryPage extends Equatable {
  const HistoryPage({required this.items, this.nextCursor});

  final List<HistoryItem> items;

  /// Opaque cursor for the next page, or null on the last page.
  final String? nextCursor;

  @override
  List<Object?> get props => [items, nextCursor];
}
