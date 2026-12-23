import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/notifications/data/datasources/notifications_data_source.dart';

/// [NotificationsDataSource] on the real `GET /v1/notifications`,
/// `POST /v1/notifications/{id}/read` and `POST /v1/notifications/read-all`
/// (`docs/api-contract.md`).
class ApiNotificationsDataSource implements NotificationsDataSource {
  const ApiNotificationsDataSource(this._api);

  static const _path = '/v1/notifications';

  final ApiClient _api;

  @override
  Future<Map<String, dynamic>> list({
    required int limit,
    required String? cursor,
  }) async {
    final response = await _api.get(
      _path,
      queryParameters: {
        'limit': limit,
        'cursor': ?cursor,
      },
    );
    if (response is! Map<String, dynamic>) {
      throw const ServerException('invalid_response');
    }
    final rawItems = response['items'];
    if (rawItems is! List) {
      throw const ServerException('invalid_response');
    }
    return response;
  }

  @override
  Future<void> markRead(String notificationId) async {
    await _api.post('$_path/${Uri.encodeComponent(notificationId)}/read');
  }

  @override
  Future<void> markAllRead() async {
    await _api.post('$_path/read-all');
  }
}
