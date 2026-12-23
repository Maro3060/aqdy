import 'package:aqdy/features/history/domain/entities/history_filter.dart';
import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:aqdy/features/history/domain/repositories/history_repository.dart';
import 'package:equatable/equatable.dart';

const _unset = Object();

/// The drawer history section state.
class HistoryState extends Equatable {
  const HistoryState({
    this.filter = const HistoryFilter(),
    this.items = const [],
    this.nextCursor,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.loadError,
    this.loadMoreError,
    this.deleteError,
  });

  final HistoryFilter filter;
  final List<HistoryItem> items;
  final String? nextCursor;
  final bool isLoading;
  final bool isLoadingMore;

  /// Set when the first page (or a new filter page) fails.
  final HistoryErrorCode? loadError;

  /// Set when the next page fails; the loaded page stays visible.
  final HistoryErrorCode? loadMoreError;

  /// Set once after a delete fails; the widget shows it and clears it.
  final HistoryErrorCode? deleteError;

  bool get hasMore => nextCursor != null;

  bool get hasActiveFilters => !filter.isEmpty;

  HistoryState copyWith({
    HistoryFilter? filter,
    List<HistoryItem>? items,
    Object? nextCursor = _unset,
    bool? isLoading,
    bool? isLoadingMore,
    Object? loadError = _unset,
    Object? loadMoreError = _unset,
    Object? deleteError = _unset,
  }) {
    return HistoryState(
      filter: filter ?? this.filter,
      items: items ?? this.items,
      nextCursor: identical(nextCursor, _unset)
          ? this.nextCursor
          : nextCursor as String?,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadError: identical(loadError, _unset)
          ? this.loadError
          : loadError as HistoryErrorCode?,
      loadMoreError: identical(loadMoreError, _unset)
          ? this.loadMoreError
          : loadMoreError as HistoryErrorCode?,
      deleteError: identical(deleteError, _unset)
          ? this.deleteError
          : deleteError as HistoryErrorCode?,
    );
  }

  @override
  List<Object?> get props => [
    filter,
    items,
    nextCursor,
    isLoading,
    isLoadingMore,
    loadError,
    loadMoreError,
    deleteError,
  ];
}
