import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/history/data/datasources/history_data_source.dart';
import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:aqdy/features/history/domain/entities/history_page.dart';
import 'package:aqdy/features/history/domain/repositories/history_repository.dart';

/// Turns data-source exceptions into [Result]s for the cubit.
class HistoryRepositoryImpl implements HistoryRepository {
  const HistoryRepositoryImpl(this._source, this._mapper);

  final HistoryDataSource _source;
  final FailureMapper _mapper;

  @override
  Future<Result<HistoryPage>> fetchChats({
    String? query,
    List<HistoryRisk> risks = const [],
    List<HistoryContractType> types = const [],
    DateTime? from,
    DateTime? to,
    int limit = 20,
    String? cursor,
  }) async {
    try {
      return Result.success(
        await _source.fetchChats(
          query: query,
          risks: risks,
          types: types,
          from: from,
          to: to,
          limit: limit,
          cursor: cursor,
        ),
      );
    } catch (error) {
      return Result.failure(_mapper.map(error));
    }
  }

  @override
  Future<Result<void>> deleteChat(String chatId) async {
    try {
      await _source.deleteChat(chatId);
      return const Success<void>(null);
    } catch (error) {
      return Result.failure(_mapper.map(error));
    }
  }
}
