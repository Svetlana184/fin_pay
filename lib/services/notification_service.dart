import 'api_client.dart';

class NotificationService {
  final _client = ApiClient();

  /// GET /api/users/me/notifications-count
  Future<int> getUnreadCount() async {
    try {
      final res = await _client.get('/api/users/me/notifications-count');
      final data = res['data'];
      if (data != null && data['unread_count'] != null) {
        return (data['unread_count'] as num).toInt();
      }
      return 0;
    } catch (e) {
      print('Error loading notifications count: $e');
      return 0;
    }
  }
}