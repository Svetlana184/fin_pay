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
    // Форматируем дату для списка чатов
    String displayDate = '';
    if (json['last_message_at'] != null) {
      try {
        final date = DateTime.parse(json['last_message_at'].toString());
        displayDate = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
      } catch (_) {}
    }

    return Conversation(
      id: json['id']?.toString() ?? '',
      sender: json['subject'] as String? ?? 'Диалог с банком',
      senderType: 'bank', // В БД тип не хранится, ставим банк для иконки
      lastMessage: json['last_message'] as String? ?? 'Нет сообщений',
      date: displayDate,
      icon: '',
      iconColor: '0xFF3B2F9F', // Фиолетовый цвет
      isUnread: (json['unread_count'] as int? ?? 0) > 0,
      messages: [], // Сообщения подгрузим отдельно
    );
  }
}

class Message {
  final String id;
  final String text;
  final bool isOutgoing;
  final String timestamp;
  final String? date; // разделитель даты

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