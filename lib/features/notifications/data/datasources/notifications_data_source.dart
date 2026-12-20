/// Notifications feed endpoints (`docs/api-contract.md`, "Notifications").
/// Returns raw JSON; the repository maps to domain.
abstract interface class NotificationsDataSource {
  /// `GET /v1/notifications?limit=&cursor=`. Returns the raw page JSON.
  Future<Map<String, dynamic>> list({
    required int limit,
    required String? cursor,
  });

  /// `POST /v1/notifications/{notification_id}/read`. Returns 204.
  Future<void> markRead(String notificationId);

  /// `POST /v1/notifications/read-all`. Returns 204.
  Future<void> markAllRead();
}
