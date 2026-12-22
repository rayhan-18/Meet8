import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../api/api_service.dart';
import '../models/chat.dart';
import '../service/notification_service.dart';
import '../widget/chat_format.dart';
import '../widget/chat_widgets.dart';

class ChatRoomScreen extends StatefulWidget {
  final int chatId;
  final String title;
  final int avatarSeed;

  const ChatRoomScreen({
    super.key,
    required this.chatId,
    required this.title,
    this.avatarSeed = 0,
  });

  static int? activeChatId;
  static int? openChatId;

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen>
    with WidgetsBindingObserver {
  static const Duration _pollInterval = Duration(seconds: 5);

  final ApiService _api = ApiService();
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final Random _random = Random();
  final List<ChatMessage> _messages = [];

  int _deliveredUpTo = 0;
  int _readUpTo = 0;
  bool _hasMore = false;
  bool _loading = true;
  bool _fetching = false;
  bool _loadingOlder = false;
  String? _error;
  Timer? _pollTimer;
  StreamSubscription<RemoteMessage>? _pushSub;

  @override
  void initState() {
    super.initState();
    ChatRoomScreen.activeChatId = widget.chatId;
    ChatRoomScreen.openChatId = widget.chatId;
    WidgetsBinding.instance.addObserver(this);
    _pushSub = NotificationService.onForegroundMessage.listen((message) {
      final type = message.data['type']?.toString();
      final chatId = int.tryParse(message.data['chat_id']?.toString() ?? '');
      if (chatId == widget.chatId &&
          (type == 'chat' ||
              type == 'chat_read' ||
              type == 'chat_delivered')) {
        _fetchNew();
      }
    });
    _scroll.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    if (ChatRoomScreen.activeChatId == widget.chatId) {
      ChatRoomScreen.activeChatId = null;
    }
    if (ChatRoomScreen.openChatId == widget.chatId) {
      ChatRoomScreen.openChatId = null;
    }
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _pushSub?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ChatRoomScreen.activeChatId = widget.chatId;
      _fetchNew();
      _startPolling();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      if (ChatRoomScreen.activeChatId == widget.chatId) {
        ChatRoomScreen.activeChatId = null;
      }
      _pollTimer?.cancel();
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      _pollInterval,
      (_) => _fetchNew(),
    );
  }

  Future<void> _loadInitial() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      await _waitForLogin();
      final page = await _api.getMessages(widget.chatId);
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(page.messages);
        _sortMessages();
        _deliveredUpTo = page.deliveredUpTo;
        _readUpTo = page.readUpTo;
        _hasMore = page.hasMore;
        _loading = false;
      });
      _markRead();
      _startPolling();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat pesan: $e';
        _loading = false;
      });
    }
  }

  Future<void> _waitForLogin() async {
    if (FirebaseAuth.instance.currentUser != null) return;
    await FirebaseAuth.instance
        .authStateChanges()
        .firstWhere((user) => user != null)
        .timeout(
          const Duration(seconds: 5),
          onTimeout: () => null,
        );
  }

  int get _lastServerId {
    var result = 0;
    for (final message in _messages) {
      final id = message.id;
      if (id != null && id > result) result = id;
    }
    return result;
  }

  int? get _firstServerId {
    int? result;
    for (final message in _messages) {
      final id = message.id;
      if (id != null && (result == null || id < result)) {
        result = id;
      }
    }
    return result;
  }

  Future<void> _fetchNew() async {
    if (_fetching || _loading || !mounted) return;
    _fetching = true;
    try {
      final page = await _api.getMessages(
        widget.chatId,
        afterId: _lastServerId,
      );
      if (!mounted) return;
      var hasIncoming = false;
      setState(() {
        for (final message in page.messages) {
          if (_mergeFromServer(message) && !message.isMine) {
            hasIncoming = true;
          }
        }
        _sortMessages();
        _deliveredUpTo = page.deliveredUpTo;
        _readUpTo = page.readUpTo;
      });
      if (hasIncoming) _markRead();
    } on ApiException catch (e) {
      debugPrint('[CHAT] Gagal mengambil pesan baru: $e');
    } catch (e) {
      debugPrint('[CHAT] Gagal mengambil pesan baru: $e');
    } finally {
      _fetching = false;
    }
  }

  bool _mergeFromServer(ChatMessage message) {
    if (message.id != null &&
        _messages.any((item) => item.id == message.id)) {
      return false;
    }
    final pendingIndex = _messages.indexWhere(
      (item) =>
          item.id == null &&
          item.clientId != null &&
          item.clientId == message.clientId,
    );
    if (pendingIndex >= 0) {
      _messages[pendingIndex] = message;
      return false;
    }
    _messages.add(message);
    return true;
  }

  void _sortMessages() {
    _messages.sort((a, b) {
      final aId = a.id;
      final bId = b.id;
      if (aId != null && bId != null) return aId.compareTo(bId);
      if (aId != null) return -1;
      if (bId != null) return 1;
      return a.createdAt.compareTo(b.createdAt);
    });
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    if (position.maxScrollExtent <= 0) return;
    if (position.pixels > position.maxScrollExtent - 200) {
      _loadOlder();
    }
  }

  Future<void> _loadOlder() async {
    final firstId = _firstServerId;
    if (!_hasMore || _loadingOlder || firstId == null) return;
    setState(() => _loadingOlder = true);
    try {
      final page = await _api.getMessages(
        widget.chatId,
        beforeId: firstId,
      );
      if (!mounted) return;
      setState(() {
        for (final message in page.messages) {
          _mergeFromServer(message);
        }
        _sortMessages();
        _hasMore = page.hasMore;
      });
    } on ApiException catch (e) {
      debugPrint('[CHAT] Gagal memuat pesan lama: $e');
    } catch (e) {
      debugPrint('[CHAT] Gagal memuat pesan lama: $e');
    } finally {
      if (mounted) {
        setState(() => _loadingOlder = false);
      }
    }
  }

  Future<void> _markRead() async {
    try {
      await _api.markChatRead(widget.chatId);
    } on ApiException catch (e) {
      debugPrint('[CHAT] Gagal menandai dibaca: $e');
    } catch (e) {
      debugPrint('[CHAT] Gagal menandai dibaca: $e');
    }
  }

  String _newClientId() {
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    return '$timestamp-${_random.nextInt(1 << 32)}';
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    final pending = ChatMessage.pending(
      conversationId: widget.chatId,
      body: text,
      clientId: _newClientId(),
    );
    setState(() {
      _messages.add(pending);
      _sortMessages();
    });
    _scrollToBottom();
    await _deliver(pending);
  }

  Future<void> _deliver(ChatMessage pending) async {
    final clientId = pending.clientId;
    if (clientId == null) return;
    try {
      final saved = await _api.sendMessage(
        widget.chatId,
        pending.body,
        clientId,
      );
      if (!mounted) return;
      setState(() {
        final index = _messages.indexWhere(
          (message) =>
              message.clientId == clientId && message.id == null,
        );
        if (index >= 0) {
          _messages[index] = saved;
        } else {
          _mergeFromServer(saved);
        }
        _sortMessages();
      });
    } on ApiException catch (e) {
      debugPrint('[CHAT] Gagal mengirim: $e');
      _markFailed(clientId);
    } catch (e) {
      debugPrint('[CHAT] Gagal mengirim: $e');
      _markFailed(clientId);
    }
  }

  void _markFailed(String clientId) {
    if (!mounted) return;
    setState(() {
      final index = _messages.indexWhere(
        (message) =>
            message.clientId == clientId && message.id == null,
      );
      if (index >= 0) {
        _messages[index] = _messages[index].copyWith(
          localStatus: MessageStatus.failed,
        );
      }
    });
  }

  void _retry(ChatMessage failed) {
    final again = failed.copyWith(
      localStatus: MessageStatus.sending,
    );
    setState(() {
      final index = _messages.indexWhere(
        (message) =>
            message.clientId == failed.clientId && message.id == null,
      );
      if (index >= 0) {
        _messages[index] = again;
      }
    });
    _deliver(again);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ChatColors.background,
      appBar: AppBar(
        backgroundColor: ChatColors.primary,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Row(
          children: [
            ChatAvatar(
              name: widget.title,
              seed: widget.avatarSeed,
              radius: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.title,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(child: _buildMessages()),
          _buildInput(),
        ],
      ),
    );
  }

  Widget _buildMessages() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadInitial,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_messages.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada pesan.\nSapa duluan!',
          textAlign: TextAlign.center,
        ),
      );
    }

    final rows = <Widget>[];
    for (var i = 0; i < _messages.length; i++) {
      final message = _messages[i];
      if (i == 0 ||
          !hariSama(
            _messages[i - 1].createdAt,
            message.createdAt,
          )) {
        rows.add(DateChip(date: message.createdAt));
      }
      rows.add(
        MessageBubble(
          message: message,
          status: message.isMine
              ? message.statusWith(
                  deliveredUpTo: _deliveredUpTo,
                  readUpTo: _readUpTo,
                )
              : null,
          onRetry: () => _retry(message),
        ),
      );
    }

    if (_loadingOlder) {
      rows.insert(
        0,
        const Padding(
          padding: EdgeInsets.all(8),
          child: Center(
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final reversed = rows.reversed.toList();
    return ListView.builder(
      controller: _scroll,
      reverse: true,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: reversed.length,
      itemBuilder: (_, index) => reversed[index],
    );
  }

  Widget _buildInput() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Ketik pesan',
                    border: InputBorder.none,
                    counterText: '',
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            FloatingActionButton.small(
              heroTag: 'send-chat-message',
              backgroundColor: ChatColors.primary,
              foregroundColor: Colors.white,
              onPressed: _send,
              child: const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}
