import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/app_notification.dart';
import '../models/chat.dart';
import '../models/run.dart';
import '../models/user_profile.dart';
import 'api_config.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  final Map<String, String> errors;

  const ApiException(this.message, {this.status, this.errors = const {}});

  @override
  String toString() => message;
}

class ApiService {
  ApiService({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final String baseUrl;
  final http.Client _client;

  Future<String?> getIdToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return user.getIdToken();
  }

  Future<Map<String, dynamic>> _requestFull(
    String method,
    String path, {
    Map<String, String>? queryParams,
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(
      queryParameters: queryParams?.isEmpty ?? true ? null : queryParams,
    );

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (auth) {
      final token = await getIdToken();
      if (token == null || token.isEmpty) {
        throw const ApiException(
          'Kamu belum login. Silakan login dulu.',
          status: 401,
        );
      }
      headers['Authorization'] = 'Bearer $token';
    }

    http.Response response;
    try {
      final requestBody = body == null ? null : jsonEncode(body);
      switch (method) {
        case 'GET':
          response = await _client.get(uri, headers: headers).timeout(ApiConfig.timeout);
          break;
        case 'POST':
          response = await _client
              .post(uri, headers: headers, body: requestBody)
              .timeout(ApiConfig.timeout);
          break;
        case 'PUT':
          response = await _client
              .put(uri, headers: headers, body: requestBody)
              .timeout(ApiConfig.timeout);
          break;
        case 'PATCH':
          response = await _client
              .patch(uri, headers: headers, body: requestBody)
              .timeout(ApiConfig.timeout);
          break;
        case 'DELETE':
          response =
              await _client.delete(uri, headers: headers).timeout(ApiConfig.timeout);
          break;
        default:
          throw ApiException('Method HTTP tidak didukung: $method');
      }
    } on TimeoutException {
      throw const ApiException(
        'Backend tidak merespons (timeout 15 detik). '
        'Pastikan server Flask sudah jalan dan base URL benar.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Tidak bisa terhubung ke backend. '
        'Pastikan server Flask sudah jalan dan HP/emulator satu jaringan.',
      );
    }

    return _handleResponse(response);
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    Map<String, dynamic> json;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('Respons backend tidak valid (bukan JSON object).');
      }
      json = decoded;
    } on FormatException {
      throw ApiException(
        'Respons backend tidak valid (bukan JSON). Status: ${response.statusCode}',
        status: response.statusCode,
      );
    }

    if (json['success'] != true) {
      final errors = <String, String>{};
      final rawErrors = json['errors'];
      if (rawErrors is Map) {
        rawErrors.forEach((key, value) {
          errors[key.toString()] = value.toString();
        });
      }
      throw ApiException(
        (json['message'] as String?)?.isNotEmpty == true
            ? json['message'] as String
            : 'Terjadi kesalahan di server.',
        status: response.statusCode,
        errors: errors,
      );
    }

    return json;
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, String>? queryParams,
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final json = await _requestFull(
      method,
      path,
      queryParams: queryParams,
      body: body,
      auth: auth,
    );
    return json['data'];
  }

  Future<bool> checkHealth() async {
    try {
      await _request('GET', '/api/health', auth: false);
      return true;
    } on ApiException {
      return false;
    }
  }

  Future<UserProfile> loginToBackend() async {
    final data = await _request('POST', '/api/me/login');
    return UserProfile.fromJson(_asMap(data));
  }

  Future<UserProfile> getProfile() async {
    final data = await _request('GET', '/api/me');
    return UserProfile.fromJson(_asMap(data));
  }

  Future<UserProfile> updateProfile(Map<String, dynamic> body) async {
    final data = await _request('PUT', '/api/me', body: body);
    return UserProfile.fromJson(_asMap(data));
  }

  Future<void> registerDevice(String token) async {
    if (token.isEmpty) return;
    await _request('POST', '/api/me/devices', body: {
      'fcm_token': token,
      'platform': 'android',
      'device_name': defaultTargetPlatform.name,
    });
  }

  Future<void> unregisterDevice(String token) async {
    if (token.isEmpty) return;
    try {
      await _request(
        'DELETE',
        '/api/me/devices/${Uri.encodeComponent(token)}',
      );
    } on ApiException catch (e) {
      if (e.status == 404) return;
      rethrow;
    }
  }

  Future<({List<AppNotification> list, int unreadCount})> getNotifications({
    bool unreadOnly = false,
    int limit = 20,
    int offset = 0,
  }) async {
    final uri = Uri.parse('$baseUrl/api/me/notifications').replace(
      queryParameters: {
        'limit': '$limit',
        'offset': '$offset',
        if (unreadOnly) 'unread': '1',
      },
    );
    final token = await getIdToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Kamu belum login. Silakan login dulu.',
        status: 401,
      );
    }
    http.Response response;
    try {
      response = await _client.get(uri, headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      }).timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const ApiException(
        'Backend tidak merespons (timeout 15 detik). '
        'Pastikan server Flask sudah jalan dan base URL benar.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Tidak bisa terhubung ke backend. '
        'Pastikan server Flask sudah jalan dan HP/emulator satu jaringan.',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw ApiException(
        (decoded is Map ? decoded['message'] as String? : null) ??
            'Gagal memuat notifikasi.',
        status: response.statusCode,
      );
    }
    final rawList = decoded['data'];
    final list = <AppNotification>[];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          list.add(AppNotification.fromJson(item));
        } else if (item is Map) {
          list.add(AppNotification.fromJson(
            item.map((k, v) => MapEntry(k.toString(), v)),
          ));
        }
      }
    }
    final unreadCount = decoded['unread_count'];
    return (
      list: list,
      unreadCount: unreadCount is int
          ? unreadCount
          : int.tryParse(unreadCount.toString()) ?? 0,
    );
  }

  Future<void> markRead(int id) async {
    await _request('PATCH', '/api/me/notifications/$id/read');
  }

  Future<void> markAllRead() async {
    await _request('PATCH', '/api/me/notifications/read-all');
  }

  Future<List<ChatUser>> getContacts({String search = ''}) async {
    final keyword = search.trim();
    final data = await _request(
      'GET',
      '/api/me/contacts',
      queryParams: keyword.isEmpty ? null : {'search': keyword},
    );
    return _asMapList(data).map(ChatUser.fromJson).toList();
  }

  Future<ChatList> getChats() async {
    final json = await _requestFull('GET', '/api/me/chats');
    final items =
        _asMapList(json['data']).map(Conversation.fromJson).toList();
    return ChatList(
      items: items,
      totalUnread: _asInt(json['total_unread']),
    );
  }

  Future<Conversation> openChat(int userId) async {
    final data = await _request(
      'POST',
      '/api/me/chats',
      body: {'user_id': userId},
    );
    return Conversation.fromJson(_asMap(data));
  }

  Future<MessagePage> getMessages(
    int chatId, {
    int? afterId,
    int? beforeId,
    int? limit,
  }) async {
    final queryParams = <String, String>{
      if (afterId != null) 'after_id': '$afterId',
      if (beforeId != null) 'before_id': '$beforeId',
      if (limit != null) 'limit': '$limit',
    };
    final json = await _requestFull(
      'GET',
      '/api/me/chats/$chatId/messages',
      queryParams: queryParams.isEmpty ? null : queryParams,
    );
    final messages =
        _asMapList(json['data']).map(ChatMessage.fromJson).toList();
    return MessagePage(
      messages: messages,
      deliveredUpTo: _asInt(json['delivered_up_to']),
      readUpTo: _asInt(json['read_up_to']),
      hasMore: _asBool(json['has_more']),
    );
  }

  Future<ChatMessage> sendMessage(
    int chatId,
    String body,
    String clientId,
  ) async {
    final data = await _request(
      'POST',
      '/api/me/chats/$chatId/messages',
      body: {'body': body, 'client_id': clientId},
    );
    return ChatMessage.fromJson(_asMap(data));
  }

  Future<void> markChatRead(int chatId, {int? lastMessageId}) async {
    await _request(
      'PATCH',
      '/api/me/chats/$chatId/read',
      body: lastMessageId == null
          ? null
          : {'last_message_id': lastMessageId},
    );
  }

  Future<RunSummary> saveRun(NewRun run) async {
    final data = await _request('POST', '/api/me/runs', body: run.toJson());
    return RunSummary.fromJson(_asMap(data));
  }

  Future<RunHistoryPage> getRuns({int? beforeId, int limit = 20}) async {
    final queryParams = <String, String>{
      'limit': '$limit',
      if (beforeId != null) 'before_id': '$beforeId',
    };
    final json = await _requestFull(
      'GET',
      '/api/me/runs',
      queryParams: queryParams,
    );
    return RunHistoryPage(
      items: _asMapList(json['data']).map(RunSummary.fromJson).toList(),
      hasMore: _asBool(json['has_more']),
      totals: RunTotals.fromJson(
        json['summary'] is Map ? _asMap(json['summary']) : null,
      ),
    );
  }

  Future<RunDetail> getRun(int runId) async {
    final data = await _request('GET', '/api/me/runs/$runId');
    return RunDetail.fromJson(_asMap(data));
  }

  Future<void> deleteRun(int runId) async {
    await _request('DELETE', '/api/me/runs/$runId');
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    return <String, dynamic>{};
  }

  static List<Map<String, dynamic>> _asMapList(dynamic value) {
    if (value is! List) return <Map<String, dynamic>>[];
    return value.whereType<Map>().map(_asMap).toList();
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }

  static bool _asBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final v = value.trim().toLowerCase();
      return v == 'true' || v == '1';
    }
    return false;
  }
}
