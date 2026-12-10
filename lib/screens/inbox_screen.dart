import 'package:flutter/material.dart';

import '../api/api_service.dart';
import '../models/app_notification.dart';
import 'notification_detail_screen.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  final _api = ApiService();
  List<AppNotification> _items = [];
  int _unreadCount = 0;
  bool _loading = true;
  bool _markingAll = false;
  bool _unreadOnly = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final result = await _api.getNotifications(unreadOnly: _unreadOnly);
      if (!mounted) return;
      setState(() {
        _items = result.list;
        _unreadCount = result.unreadCount;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _open(AppNotification item) async {
    if (item.id != null && !item.isRead) {
      try {
        await _api.markRead(item.id!);
        if (!mounted) return;
        setState(() {
          _items = _items
              .map(
                (e) => e.id == item.id
                    ? e.copyWith(isRead: true, readAt: DateTime.now())
                    : e,
              )
              .toList();
          if (_unreadCount > 0) _unreadCount -= 1;
        });
      } on ApiException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
    if (!mounted) return;
    final data = <String, dynamic>{
      ...item.data,
      'title': item.title ?? '-',
      'body': item.body ?? '-',
      'target_type': item.targetType ?? '-',
      'created_at': item.createdAt?.toLocal().toString().split('.')[0] ?? '-',
      'is_read': item.isRead ? 'Sudah dibaca' : 'Belum dibaca',
    };
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationDetailScreen(data: data),
      ),
    );
    if (_unreadOnly) _load();
  }

  Future<void> _markAllRead() async {
    setState(() => _markingAll = true);
    try {
      await _api.markAllRead();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Semua notifikasi ditandai dibaca')),
      );
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  String _timeLabel(AppNotification item) {
    final created = item.createdAt;
    if (created == null) return '';
    final local = created.toLocal();
    final now = DateTime.now();
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    }
    return '${local.day}/${local.month}/${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _unreadCount > 0
              ? 'Kotak Masuk ($_unreadCount belum dibaca)'
              : 'Kotak Masuk',
        ),
        actions: [
          if (_unreadCount > 0)
            IconButton(
              icon: _markingAll
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.done_all),
              tooltip: 'Tandai semua dibaca',
              onPressed: _markingAll ? null : _markAllRead,
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_loadError!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment<bool>(
                            value: false,
                            label: Text('Semua'),
                            icon: Icon(Icons.inbox),
                          ),
                          ButtonSegment<bool>(
                            value: true,
                            label: Text('Belum dibaca'),
                            icon: Icon(Icons.mark_email_unread),
                          ),
                        ],
                        selected: {_unreadOnly},
                        onSelectionChanged: (selected) {
                          setState(() => _unreadOnly = selected.first);
                          _load();
                        },
                      ),
                    ),
                    Expanded(
                      child: _items.isEmpty
                          ? Center(
                              child: Text(
                                _unreadOnly
                                    ? 'Semua notifikasi sudah dibaca'
                                    : 'Belum ada notifikasi',
                                textAlign: TextAlign.center,
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _load,
                              child: ListView.separated(
                                itemCount: _items.length,
                                separatorBuilder: (_, _) => const Divider(
                                  height: 1,
                                ),
                                itemBuilder: (context, index) {
                                  final item = _items[index];
                                  return ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: item.isRead
                                          ? Colors.grey.shade200
                                          : Theme.of(context)
                                              .colorScheme
                                              .primaryContainer,
                                      child: Icon(
                                        item.isRead
                                            ? Icons.notifications_outlined
                                            : Icons.notifications_active,
                                        color: item.isRead
                                            ? Colors.grey
                                            : Theme.of(context)
                                                .colorScheme
                                                .primary,
                                      ),
                                    ),
                                    title: Text(
                                      item.title ?? '(Tanpa judul)',
                                      style: TextStyle(
                                        fontWeight: item.isRead
                                            ? FontWeight.normal
                                            : FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if ((item.body ?? '').isNotEmpty)
                                          Text(
                                            item.body!,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _timeLabel(item),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                    trailing: item.isRead
                                        ? null
                                        : Container(
                                            width: 10,
                                            height: 10,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                            ),
                                          ),
                                    onTap: () => _open(item),
                                  );
                                },
                              ),
                            ),
                    ),
                  ],
                ),
    );
  }
}
