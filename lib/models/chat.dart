class Channel {
  const Channel({required this.id, required this.name, required this.description});

  final int id;
  final String name;
  final String description;

  factory Channel.fromMap(Map<String, dynamic> m) => Channel(
        id: m['id'] as int,
        name: m['name'] as String,
        description: (m['description'] as String?) ?? '',
      );
}

class Message {
  const Message({
    required this.id,
    required this.channelId,
    required this.userId,
    required this.body,
    this.attachmentPath,
    this.orderId,
    required this.createdAt,
    this.clientId,
    this.thumb,
    this.pending = false,
  });

  final int id;
  final int channelId;
  final String userId;
  final String body;
  final String? attachmentPath;
  final int? orderId;
  final DateTime createdAt;
  final String? clientId;

  /// Picha ndogo (base64) ya kiambatisho, kwa blur wakati picha inapakia.
  final String? thumb;

  /// Bado inatumwa (optimistic): imeonyeshwa kabla seva haijajibu.
  final bool pending;

  factory Message.fromMap(Map<String, dynamic> m) => Message(
        id: m['id'] as int,
        channelId: m['channel_id'] as int,
        userId: m['user_id'] as String,
        body: (m['body'] as String?) ?? '',
        attachmentPath: m['attachment_path'] as String?,
        orderId: m['order_id'] as int?,
        createdAt: DateTime.parse(m['created_at'] as String),
        clientId: m['client_id'] as String?,
        thumb: m['attachment_thumb'] as String?,
      );

  /// Namba ya order ya kwanza iliyotajwa kama "#123" kwenye ujumbe.
  static int? findOrderRef(String text) {
    final match = RegExp(r'(?:^|\s)#(\d{1,9})\b').firstMatch(text);
    return match == null ? null : int.parse(match.group(1)!);
  }
}
