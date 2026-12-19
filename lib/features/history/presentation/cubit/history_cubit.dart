import 'dart:async';

import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/history/domain/entities/history_filter.dart';
import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:aqdy/features/history/domain/repositories/history_repository.dart';
import 'package:aqdy/features/history/presentation/cubit/history_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Owns the drawer history query, pages, filters and delete actions.
///
/// Search is debounced; filter changes load the first page immediately. Each
/// request carries a generation number so a slow response for an old query or
/// filter can never overwrite newer results.
class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(
    this._repository, {
    this.searchDebounce = const Duration(milliseconds: 350),
  }) : super(const HistoryState());

  static const _pageSize = 20;

  final HistoryRepository _repository;
  final Duration searchDebounce;

  Timer? _searchTimer;
  int _requestId = 0;
  bool _started = false;

  /// Loads the first page once; safe to call from `initState`.
  Future<void> ensureLoaded() async {
    if (_started) return;
    _started = true;
    await _fetchFirstPage();
  }

  /// Retries the current query from page one.
  Future<void> reload() async {
    _started = true;
    _searchTimer?.cancel();
    await _fetchFirstPage();
  }

  /// Updates the search text and loads results after the debounce.
  void setQuery(String value) {
    final query = value.trim();
    if (query == state.filter.query) return;
    _searchTimer?.cancel();
    _requestId++; // Invalidate any response already in flight.
    emit(state.copyWith(filter: state.filter.copyWith(query: query)));
    _searchTimer = Timer(searchDebounce, () {
      unawaited(_fetchFirstPage());
    });
  }

  Future<void> toggleRisk(HistoryRisk risk) {
    final risks = [...state.filter.risks];
    if (!risks.remove(risk)) risks.add(risk);
    return _applyFilter(state.filter.copyWith(risks: _sorted(risks)));
  }

  Future<void> setTypes(Iterable<HistoryContractType> types) {
    return _applyFilter(state.filter.copyWith(types: _sorted(types)));
  }

  /// Sets an inclusive local calendar-day range, or clears it with two nulls.
  Future<void> setDateRange(DateTime? from, DateTime? to) {
    if (from == null || to == null) return clearDateRange();
    final start = _day(from);
    final end = _day(to);
    final ordered = start.isAfter(end)
        ? state.filter.copyWith(from: end, to: start)
        : state.filter.copyWith(from: start, to: end);
    return _applyFilter(ordered);
  }

  Future<void> clearDateRange() {
    return _applyFilter(state.filter.copyWith(clearDate: true));
  }

  /// Loads the next page for the current filters.
  Future<void> loadMore() async {
    final cursor = state.nextCursor;
    if (cursor == null || state.isLoading || state.isLoadingMore) return;

    final requestId = _requestId;
    final filter = state.filter;
    emit(state.copyWith(isLoadingMore: true, loadMoreError: null));

    final result = await _repository.fetchChats(
      query: filter.query,
      risks: filter.risks,
      types: filter.types,
      from: filter.from,
      to: filter.to,
      limit: _pageSize,
      cursor: cursor,
    );
    if (isClosed || requestId != _requestId) return;

    switch (result) {
      case Success(:final value):
        emit(
          state.copyWith(
            items: [...state.items, ...value.items],
            nextCursor: value.nextCursor,
            isLoadingMore: false,
            loadMoreError: null,
          ),
        );
      case ResultFailure(:final failure):
        emit(
          state.copyWith(
            isLoadingMore: false,
            loadMoreError: historyErrorCodeOf(failure),
          ),
        );
    }
  }

  /// Deletes a chat, removing it from the list on success.
  Future<bool> deleteChat(String chatId) async {
    final result = await _repository.deleteChat(chatId);
    if (isClosed) return false;

    return result.when(
      success: (_) {
        emit(
          state.copyWith(
            items: List.unmodifiable(
              state.items.where((item) => item.chatId != chatId),
            ),
            deleteError: null,
          ),
        );
        return true;
      },
      failure: (failure) {
        emit(state.copyWith(deleteError: historyErrorCodeOf(failure)));
        return false;
      },
    );
  }

  void clearDeleteError() {
    if (state.deleteError == null) return;
    emit(state.copyWith(deleteError: null));
  }

  Future<void> _applyFilter(HistoryFilter filter) {
    _searchTimer?.cancel();
    emit(state.copyWith(filter: filter));
    return _fetchFirstPage();
  }

  Future<void> _fetchFirstPage() async {
    final filter = state.filter;
    final requestId = ++_requestId;
    emit(
      state.copyWith(
        items: const [],
        nextCursor: null,
        isLoading: true,
        isLoadingMore: false,
        loadError: null,
        loadMoreError: null,
      ),
    );

    final result = await _repository.fetchChats(
      query: filter.query,
      risks: filter.risks,
      types: filter.types,
      from: filter.from,
      to: filter.to,
      limit: _pageSize,
    );
    if (isClosed || requestId != _requestId) return;

    switch (result) {
      case Success(:final value):
        emit(
          state.copyWith(
            items: value.items,
            nextCursor: value.nextCursor,
            isLoading: false,
            loadError: null,
          ),
        );
      case ResultFailure(:final failure):
        emit(
          state.copyWith(
            items: const [],
            nextCursor: null,
            isLoading: false,
            loadError: historyErrorCodeOf(failure),
          ),
        );
    }
  }

  static List<T> _sorted<T extends Enum>(Iterable<T> values) {
    final unique = values.toSet().toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    return List.unmodifiable(unique);
  }

  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  @override
  Future<void> close() {
    _searchTimer?.cancel();
    return super.close();
  }
}
