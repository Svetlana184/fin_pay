import 'api_client.dart';

class StatsService {
  final _client = ApiClient();

  /// GET /api/transactions/stats?card_id=...&year=2024
  /// Возвращает список из 12 месяцев с полями: month, income, expense
  Future<List<Map<String, dynamic>>> getMonthlyStats({
    required String cardId,
    int? year,
  }) async {
    final query = <String, String>{
      'card_id': cardId,
      if (year != null) 'year': year.toString(),
    };
    final res = await _client.get('/api/transactions/stats', query: query);
    final List<dynamic> items = res['data'] ?? [];
    return items.map((e) => Map<String, dynamic>.from(e)).toList();
  }
}