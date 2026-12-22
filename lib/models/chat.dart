String? _asString(dynamic value) {
  if (value == null) return null;
  if (value is String) return value.isEmpty ? null : value;
  return value.toString();
}

int? _asInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is double) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

bool _asBool(dynamic value, {bool defaultValue = false}) {
  if (value == null) return defaultValue;
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final v = value.trim().toLowerCase();
    if (v == 'true' || v == '1') return true;
    if (v == 'false' || v == '0') return false;
  }
  return defaultValue;
}

DateTime _asDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value is String) {
    return DateTime.tryParse(value.trim()) ?? DateTime.now();
  }
  return DateTime.now();
}

Map<String, dynamic>? _asMapOrNull(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  return null;
}

enum MessageStatus { sending, failed, sent, delivered, read }

class ChatUser {
  final int id;
  final String? name;
  final String email;
  final String? nim;
  final String? prodi;
  final String role;
  final String? photoUrl;

  const ChatUser({
    required this.id,
    this.name,
    required this.email,
    this.nim,
    this.prodi,
    this.role = 'mahasiswa',
    this.photoUrl,
  });

  factory ChatUser.fromJson(Map<String, dynamic> json) {
    return ChatUser(
      id: _asInt(json['id']) ?? 0,
      name: _asString(json['name']),
      email: _asString(json['email']) ?? '',
      nim: _asString(json['nim']),
      prodi: _asString(json['prodi']),
      role: _asString(json['role']) ?? 'mahasiswa',
      photoUrl: _asString(json['photo_url']),
    );
  }

  String get displayName {
    if (name != null && name!.isNotEmpty) return name!;
    if (email.isNotEmpty) return email;
    return 'Pengguna';
  }
}

class ChatMessage {
  final int? id;
  final int conversationId;
  final int senderId;
  final String? senderName;
  final String body;
  final String? clientId;
  final DateTime createdAt;
  final bool isMine;
  final MessageStatus? localStatus;

  const ChatMessage({
    this.id,
    required this.conversationId,
    required this.senderId,
    this.senderName,
    required this.body,
    this.clientId,
    required this.createdAt,
    required this.isMine,
    this.localStatus,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: _asInt(json['id']),
      conversationId: _asInt(json['conversation_id']) ?? 0,
      senderId: _asInt(json['sender_id']) ?? 0,
      senderName: _asString(json['sender_name']),
      body: _asString(json['body']) ?? '',
      clientId: _asString(json['client_id']),
      createdAt: _asDateTime(json['created_at']),
      isMine: _asBool(json['is_mine']),
    );
  }

  factory ChatMessage.pending({
    required int conversationId,
    required String body,
    required String clientId,
  }) {
    return ChatMessage(
      conversationId: conversationId,
      senderId: 0,
      body: body,
      clientId: clientId,
      createdAt: DateTime.now(),
      isMine: true,
      localStatus: MessageStatus.sending,
    );
  }

  ChatMessage copyWith({MessageStatus? localStatus}) {
    return ChatMessage(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      body: body,
      clientId: clientId,
      createdAt: createdAt,
      isMine: isMine,
      localStatus: localStatus ?? this.localStatus,
    );
  }

  MessageStatus statusWith({
    required int deliveredUpTo,
    required int readUpTo,
  }) {
    if (localStatus != null) return localStatus!;
    if (id == null) return MessageStatus.sending;
    if (readUpTo >= id!) return MessageStatus.read;
    if (deliveredUpTo >= id!) return MessageStatus.delivered;
    return MessageStatus.sent;
  }
}

class Conversation {
  final int id;
  final String type;
  final String title;
  final ChatUser? peer;
  final int memberCount;
  final ChatMessage? lastMessage;
  final int unreadCount;
  final int deliveredUpTo;
  final int readUpTo;

  const Conversation({
    required this.id,
    required this.type,
    required this.title,
    this.peer,
    this.memberCount = 0,
    this.lastMessage,
    this.unreadCount = 0,
    this.deliveredUpTo = 0,
    this.readUpTo = 0,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    final peerJson = _asMapOrNull(json['peer']);
    final lastMessageJson = _asMapOrNull(json['last_message']);
    return Conversation(
      id: _asInt(json['id']) ?? 0,
      type: _asString(json['type']) ?? 'private',
      title: _asString(json['title']) ?? 'Chat',
      peer: peerJson == null ? null : ChatUser.fromJson(peerJson),
      memberCount: _asInt(json['member_count']) ?? 0,
      lastMessage: lastMessageJson == null
          ? null
          : ChatMessage.fromJson(lastMessageJson),
      unreadCount: _asInt(json['unread_count']) ?? 0,
      deliveredUpTo: _asInt(json['delivered_up_to']) ?? 0,
      readUpTo: _asInt(json['read_up_to']) ?? 0,
    );
  }

  MessageStatus? get lastMessageStatus {
    if (lastMessage?.isMine != true) return null;
    return lastMessage!.statusWith(
      deliveredUpTo: deliveredUpTo,
      readUpTo: readUpTo,
    );
  }
}

class ChatList {
  final List<Conversation> items;
  final int totalUnread;

  const ChatList({required this.items, required this.totalUnread});
}

class MessagePage {
  final List<ChatMessage> messages;
  final int deliveredUpTo;
  final int readUpTo;
  final bool hasMore;

  const MessagePage({
    required this.messages,
    required this.deliveredUpTo,
    required this.readUpTo,
    required this.hasMore,
  });
}