import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../api/api_service.dart';
import '../models/chat.dart';
import '../service/notification_service.dart';
import '../widget/chat_format.dart';
import '../widget/chat_widgets.dart';
import 'chat_room_screen.dart';
import 'contacts_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final ApiService _api = ApiService();

  ChatList? _data;
  String? _error;
  bool _loading = false;
  Timer? _pollTimer;
  StreamSubscription<RemoteMessage>? _pushSub;

  @override
  void initState() {
    super.initState();
    _load();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _load(),
    );
    _pushSub = NotificationService.onForegroundMessage.listen((message) {
      final type = message.data['type']?.toString();
      if (type == 'chat' ||
          type == 'chat_read' ||
          type == 'chat_delivered') {
        _load();
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _pushSub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    try {
      final data = await _api.getChats();
      if (!mounted) return;
      setState(() {
        _data = data;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Gagal memuat daftar chat: $e');
    } finally {
      _loading = false;
    }
  }

  Future<void> _open(Conversation conversation) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatRoomScreen(
          chatId: conversation.id,
          title: conversation.title,
          avatarSeed: conversation.peer?.id ?? conversation.id,
        ),
      ),
    );
    if (mounted) _load();
  }

  Future<void> _newChat() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ContactsScreen(),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: ChatColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Chat'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _buildBody(),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: ChatColors.accent,
        foregroundColor: Colors.white,
        tooltip: 'Chat baru',
        onPressed: _newChat,
        child: const Icon(Icons.chat),
      ),
    );
  }

  Widget _buildBody() {
    if (_data == null && _error == null) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_data == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 120),
          const Icon(
            Icons.cloud_off,
            size: 64,
            color: Colors.grey,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
            ),
          ),
          Center(
            child: ElevatedButton(
              onPressed: _load,
              child: const Text('Coba lagi'),
            ),
          ),
        ],
      );
    }

    final items = _data!.items;
    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          Icon(
            Icons.forum_outlined,
            size: 72,
            color: Colors.grey,
          ),
          SizedBox(height: 12),
          Text(
            'Belum ada percakapan.\nTekan tombol hijau untuk mulai chat.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(
        height: 1,
        indent: 80,
      ),
      itemBuilder: (_, index) => _tile(items[index]),
    );
  }

  Widget _tile(Conversation conversation) {
    final last = conversation.lastMessage;
    final unread = conversation.unreadCount > 0;
    final status = conversation.lastMessageStatus;

    return ListTile(
      onTap: () => _open(conversation),
      leading: ChatAvatar(
        name: conversation.title,
        seed: conversation.peer?.id ?? conversation.id,
      ),
      title: Text(
        conversation.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Row(
        children: [
          if (status != null) ...[
            StatusTick(status: status),
            const SizedBox(width: 3),
          ],
          Expanded(
            child: Text(
              last?.body ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: unread ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (last != null)
            Text(
              formatWaktuDaftar(last.createdAt),
              style: TextStyle(
                fontSize: 12,
                color: unread ? ChatColors.accent : Colors.grey,
              ),
            ),
          if (last != null && unread) const SizedBox(height: 4),
          if (unread)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: ChatColors.accent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                conversation.unreadCount > 99
                    ? '99+'
                    : '${conversation.unreadCount}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
