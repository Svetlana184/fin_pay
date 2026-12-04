import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../models/message.dart';

class MessageService {
  static const String baseUrl = 'http://localhost:3000';
  final _storage = const FlutterSecureStorage();

  Future<Map<String, String>> _headers() async {
    final token = await _storage.read(key: 'auth_token');
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<String> _getCurrentUserId() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) return '';
      final parts = token.split('.');
      if (parts.length != 3) return '';

      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      return payload['id']?.toString() ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<List<Conversation>> getConversations() async {
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/api/messages'),
        headers: await _headers(),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final List<dynamic> items = data['data'] ?? [];
        return items.map((e) => Conversation.fromJson(e)).toList();
      }
      return [];
    } catch (e) {
      print('Error loading conversations: $e');
      return [];
    }
  }

  Future<List<Message>> getMessages(String conversationId) async {
    try {
      final currentUserId = await _getCurrentUserId();
      final res = await http.get(
        Uri.parse('$baseUrl/api/messages/$conversationId'),
        headers: await _headers(),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final List<dynamic> items = data['data'] ?? [];
        return items.map((e) => Message.fromJson(e, currentUserId)).toList();
      }
      return [];
    } catch (e) {
      print('Error loading messages: $e');
      return [];
    }
  }

  Future<bool> sendMessage(String conversationId, String text) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/api/messages/$conversationId'),
        headers: await _headers(),
        body: jsonEncode({'message_text': text}),
      );
      return res.statusCode == 201;
    } catch (e) {
      print('Error sending message: $e');
      return false;
    }
  }
}