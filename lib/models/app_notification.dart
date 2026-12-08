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

DateTime? _asDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value.trim());
  return null;
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  return <String, dynamic>{};
}

class AppNotification {
  final int? id;
  final String? title;
  final String? body;
  final String? imageUrl;
  final Map<String, dynamic> data;
  final String? targetType;
  final DateTime? createdAt;
  final bool isRead;
  final DateTime? readAt;

  const AppNotification({
    this.id,
    this.title,
    this.body,
    this.imageUrl,
    this.data = const <String, dynamic>{},
    this.targetType,
    this.createdAt,
    this.isRead = false,
    this.readAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: _asInt(json['id']),
      title: _asString(json['title']),
      body: _asString(json['body']),
      imageUrl: _asString(json['image_url']),
      data: _asMap(json['data']),
      targetType: _asString(json['target_type']),
      createdAt: _asDateTime(json['created_at']),
      isRead: _asBool(json['is_read']),
      readAt: _asDateTime(json['read_at']),
    );
  }

  AppNotification copyWith({bool? isRead, DateTime? readAt}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      imageUrl: imageUrl,
      data: data,
      targetType: targetType,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
    );
  }
}
