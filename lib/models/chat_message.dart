enum MessageSendStatus {
  sending,
  sent,
  unconfirmed,
}

class ChatMessage {
  final String localKey;
  final String? serverId;
  final String from;
  final String to;
  final String? text;
  final String? imageLink;
  final String? localImagePath;
  final DateTime? time;
  final MessageSendStatus status;
  final bool uncertainDelivery;
  final bool isLocal;

  const ChatMessage({
    required this.localKey,
    required this.from,
    required this.to,
    this.serverId,
    this.text,
    this.imageLink,
    this.localImagePath,
    this.time,
    this.status = MessageSendStatus.sent,
    this.uncertainDelivery = false,
    this.isLocal = false,
  });

  bool get hasServerImage => imageLink != null && imageLink!.isNotEmpty;

  bool get hasLocalImage =>
      localImagePath != null && localImagePath!.isNotEmpty;

  bool get isImage => hasServerImage || hasLocalImage;

  bool get isText => text != null && text!.isNotEmpty;

  ChatMessage copyWith({
    String? localKey,
    String? serverId,
    String? from,
    String? to,
    String? text,
    String? imageLink,
    String? localImagePath,
    DateTime? time,
    MessageSendStatus? status,
    bool? uncertainDelivery,
    bool? isLocal,
  }) {
    return ChatMessage(
      localKey: localKey ?? this.localKey,
      serverId: serverId ?? this.serverId,
      from: from ?? this.from,
      to: to ?? this.to,
      text: text ?? this.text,
      imageLink: imageLink ?? this.imageLink,
      localImagePath: localImagePath ?? this.localImagePath,
      time: time ?? this.time,
      status: status ?? this.status,
      uncertainDelivery: uncertainDelivery ?? this.uncertainDelivery,
      isLocal: isLocal ?? this.isLocal,
    );
  }

  factory ChatMessage.fromJson(Object? raw) {
    if (raw is! Map) {
      throw const FormatException('Expected message JSON object');
    }

    final serverId = raw['id']?.toString().trim();
    final from = raw['from']?.toString() ?? '';
    final to = raw['to']?.toString() ?? '';
    final parsedTime = _parseUnixTime(raw['time']);

    String? text;
    String? imageLink;

    final data = raw['data'];
    if (data is Map) {
      final textData = data['Text'];
      if (textData is Map) {
        text = textData['text']?.toString();
      }

      final imageData = data['Image'];
      if (imageData is Map) {
        imageLink = imageData['link']?.toString();
      }
    }

    final resolvedKey = (serverId != null && serverId.isNotEmpty)
        ? 'server_$serverId'
        : 'server_${from}_${parsedTime?.millisecondsSinceEpoch ?? 0}_${text ?? imageLink ?? ''}';

    return ChatMessage(
      localKey: resolvedKey,
      serverId: (serverId != null && serverId.isNotEmpty) ? serverId : null,
      from: from,
      to: to,
      text: text,
      imageLink: imageLink,
      time: parsedTime,
      status: MessageSendStatus.sent,
      uncertainDelivery: false,
      isLocal: false,
    );
  }

  static DateTime? _parseUnixTime(Object? raw) {
    if (raw == null) return null;

    final int? numeric = switch (raw) {
      int value => value,
      num value => value.toInt(),
      String value => int.tryParse(value.trim()),
      _ => null,
    };

    if (numeric == null || numeric <= 0) return null;

    // Сервер может прислать UNIX-время в секундах (10 цифр) или миллисекундах (13 цифр).
    final milliseconds = numeric > 100000000000 ? numeric : numeric * 1000;
    return DateTime.fromMillisecondsSinceEpoch(milliseconds);
  }
}
