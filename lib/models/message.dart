class Conversation {
  final String id;
  final String sender;
  final String senderType;
  final String lastMessage;
  final String date;
  final String icon;
  final String iconColor;
  final bool isUnread;
  List<Message> messages;

  Conversation({
    required this.id,
    required this.sender,
    required this.senderType,
    required this.lastMessage,
    required this.date,
    required this.icon,
    required this.iconColor,
    required this.isUnread,
    required this.messages,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    final subject = json['subject'] as String? ?? 'Диалог с банком';
    final (type, color) = _resolveTypeAndColor(subject);

    String displayDate = '';
    if (json['last_message_at'] != null) {
      try {
        final date = DateTime.parse(json['last_message_at'].toString());
        // Если сообщение было сегодня — пишем "Today", иначе дату
        final now = DateTime.now();
        if (date.day == now.day && date.month == now.month && date.year == now.year) {
          displayDate = 'Today';
        } else {
          displayDate = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
        }
      } catch (_) {}
    }

    return Conversation(
      id: json['id']?.toString() ?? '',
      sender: subject,
      senderType: type,
      lastMessage: json['last_message'] as String? ?? 'Нет сообщений',
      date: displayDate,
      icon: '',
      iconColor: color,
      isUnread: (json['unread_count'] as int? ?? 0) > 0,
      messages: [],
    );
  }

  /// Определяет тип и цвет по названию диалога
  static (String, String) _resolveTypeAndColor(String subject) {
    final s = subject.toLowerCase();

    if (s.contains('bank of america') || s.contains('bank')) {
      return ('bank', '0xFF3B2F9F'); // Фиолетовый
    }
    if (s.contains('account') || s.contains('profile')) {
      return ('account', '0xFFFF4757'); // Красный
    }
    if (s.contains('alert') || s.contains('system') || s.contains('notification')) {
      return ('alert', '0xFF1890FF'); // Синий
    }
    if (s.contains('paypal') || s.contains('pay') || s.contains('payment')) {
      return ('paypal', '0xFFFFA500'); // Оранжевый
    }
    if (s.contains('withdraw') || s.contains('atm') || s.contains('cash')) {
      return ('withdraw', '0xFF20B2AA'); // Бирюзовый
    }
    if (s.contains('support') || s.contains('help')) {
      return ('support', '0xFF9C27B0'); // Фиолетовый (пурпурный)
    }

    // По умолчанию
    return ('bank', '0xFF3B2F9F');
  }
}

class Message {
  final String id;
  final String text;
  final bool isOutgoing;
  final String timestamp;
  final String? date;

  const Message({
    required this.id,
    required this.text,
    required this.isOutgoing,
    required this.timestamp,
    this.date,
  });

  factory Message.fromJson(Map<String, dynamic> json, String currentUserId) {
    String time = '';
    String? dateSeparator;
    if (json['created_at'] != null) {
      try {
        final date = DateTime.parse(json['created_at'].toString());
        time = '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
        dateSeparator = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
      } catch (_) {}
    }

    return Message(
      id: json['id']?.toString() ?? '',
      text: json['message_text'] as String? ?? '',
      isOutgoing: json['sender_id']?.toString() == currentUserId,
      timestamp: time,
      date: dateSeparator,
    );
  }
}