import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../api/api_service.dart';
import '../models/run.dart';
import '../service/notification_service.dart';
import '../widget/chat_widgets.dart';
import '../widget/fcm_token_card.dart';
import 'chat_list_screen.dart';
import 'inbox_screen.dart';
import 'profile_screen.dart';
import 'run_history_screen.dart';
import 'run_screen.dart';
import 'user_info_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isSubscribed = true;
  int _unreadCount = 0;
  int _chatUnreadCount = 0;
  RunTotals? _runTotals;
  StreamSubscription<RemoteMessage>? _pushSub;

  @override
  void initState() {
    super.initState();
    NotificationService.simpanTokenFirestore();
    _pushSub = NotificationService.onForegroundMessage.listen((message) {
      final type = message.data['type']?.toString();
      if (type == 'chat' ||
          type == 'chat_read' ||
          type == 'chat_delivered') {
        _loadChatUnreadCount();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncWithBackend();
    });
  }

  @override
  void dispose() {
    _pushSub?.cancel();
    super.dispose();
  }

  Future<void> _syncWithBackend() async {
    try {
      await ApiService().loginToBackend();
    } catch (e) {
      debugPrint('[API] Gagal login ke backend: $e');
    }
    await Future.wait([
      _loadUnreadCount(),
      _loadChatUnreadCount(),
      _loadRunTotals(),
    ]);
    await NotificationService.registerCurrentToken();
  }

  Future<void> _logout() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await ApiService().unregisterDevice(token);
      }
    } catch (e) {
      debugPrint('[API] Gagal menghapus device dari backend: $e');
    }
    await FirebaseAuth.instance.signOut();
  }

  Future<void> _loadUnreadCount() async {
    try {
      final result = await ApiService().getNotifications(limit: 1);
      if (!mounted) return;
      setState(() => _unreadCount = result.unreadCount);
    } catch (e) {
      debugPrint('[API] Gagal memuat jumlah belum dibaca: $e');
    }
  }

  Future<void> _loadChatUnreadCount() async {
    try {
      final result = await ApiService().getChats();
      if (!mounted) return;
      setState(() => _chatUnreadCount = result.totalUnread);
    } catch (e) {
      debugPrint('[API] Gagal memuat jumlah chat belum dibaca: $e');
    }
  }

  Future<void> _loadRunTotals() async {
    try {
      final runs = await ApiService().getRuns(limit: 1);
      if (!mounted) return;
      setState(() => _runTotals = runs.totals);
    } catch (e) {
      debugPrint('[API] Gagal memuat ringkasan lari: $e');
    }
  }

  Future<void> _openRun() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const RunScreen(),
      ),
    );
    if (mounted) {
      await _loadRunTotals();
    }
  }

  Future<void> _openRunHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const RunHistoryScreen(),
      ),
    );
    if (mounted) {
      await _loadRunTotals();
    }
  }

  Future<void> _openChats() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ChatListScreen(),
      ),
    );
    if (mounted) {
      await _loadChatUnreadCount();
    }
  }

  String get _chatBadgeLabel {
    return _chatUnreadCount > 99 ? '99+' : '$_chatUnreadCount';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Halaman Utama'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: _chatUnreadCount > 0
                ? Badge(
                    label: Text(_chatBadgeLabel),
                    child: const Icon(Icons.chat),
                  )
                : const Icon(Icons.chat),
            tooltip: 'Chat',
            onPressed: _openChats,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Keluar',
            onPressed: _logout,
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircleAvatar(
                          radius: 40,
                          child: Icon(Icons.person, size: 40),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Selamat Datang!',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user?.email ?? 'Tidak ada email',
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: Colors.grey[700],
                                  ),
                        ),
                        const Divider(height: 32),
                        _InfoRow(
                          icon: Icons.badge_outlined,
                          label: 'User ID (UID)',
                          value: user?.uid ?? '-',
                        ),
                        const SizedBox(height: 12),
                        _InfoRow(
                          icon: Icons.verified_user_outlined,
                          label: 'Status Email',
                          value: (user?.emailVerified ?? false)
                              ? 'Terverifikasi'
                              : 'Belum Verifikasi',
                        ),
                        const SizedBox(height: 12),
                        _InfoRow(
                          icon: Icons.calendar_today_outlined,
                          label: 'Akun Dibuat',
                          value: user?.metadata.creationTime
                                  ?.toLocal()
                                  .toString()
                                  .split('.')[0] ??
                              '-',
                        ),
                        const SizedBox(height: 12),
                        _InfoRow(
                          icon: Icons.access_time,
                          label: 'Terakhir Login',
                          value: user?.metadata.lastSignInTime
                                  ?.toLocal()
                                  .toString()
                                  .split('.')[0] ??
                              '-',
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const UserInfoScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.person_outline),
                            label: const Text('Info Pengguna'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () async {
                              final updated =
                                  await Navigator.of(context).push<bool>(
                                MaterialPageRoute(
                                  builder: (_) => const ProfileScreen(),
                                ),
                              );
                              if (updated == true && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('Profil berhasil diperbarui'),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.edit),
                            label: const Text('Edit Profil'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const InboxScreen(),
                                ),
                              );
                              if (context.mounted) _loadUnreadCount();
                            },
                            icon: _unreadCount > 0
                                ? Badge(
                                    label: Text('$_unreadCount'),
                                    child: const Icon(Icons.inbox),
                                  )
                                : const Icon(Icons.inbox),
                            label: Text(
                              _unreadCount > 0
                                  ? 'Kotak Masuk ($_unreadCount belum dibaca)'
                                  : 'Kotak Masuk',
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _openChats,
                            icon: _chatUnreadCount > 0
                                ? Badge(
                                    label: Text(_chatBadgeLabel),
                                    child: const Icon(
                                      Icons.chat,
                                      color: ChatColors.primary,
                                    ),
                                  )
                                : const Icon(
                                    Icons.chat,
                                    color: ChatColors.primary,
                                  ),
                            label: Text(
                              _chatUnreadCount > 0
                                  ? 'Chat ($_chatUnreadCount belum dibaca)'
                                  : 'Chat',
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Card(
                          elevation: 0,
                          color: Colors.deepOrange.shade50,
                          child: ListTile(
                            leading: Icon(
                              Icons.directions_run,
                              color: Colors.deepOrange.shade700,
                            ),
                            title: const Text(
                              'Lari',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              (_runTotals?.totalRuns ?? 0) > 0
                                  ? 'Total ${formatJarak(_runTotals!.totalDistanceM)} km • ${_runTotals!.totalRuns} lari'
                                  : 'Lacak jarak, waktu & pace lari Anda',
                            ),
                            trailing: TextButton(
                              onPressed: _openRunHistory,
                              child: const Text('Riwayat'),
                            ),
                            onTap: _openRun,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _logout,
                            icon: const Icon(Icons.logout),
                            label: const Text('Keluar dari Akun'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const FcmTokenCard(),
                const SizedBox(height: 16),
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Topic Kelas (${_isSubscribed ? "Aktif" : "Nonaktif"})',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                onPressed: _isSubscribed
                                    ? null
                                    : () async {
                                        await NotificationService
                                            .subscribeKelas();
                                        setState(() => _isSubscribed = true);
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content:
                                                Text('Subscribe topic kelas'),
                                          ),
                                        );
                                      },
                                child: const Text('Subscribe'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: !_isSubscribed
                                    ? null
                                    : () async {
                                        await NotificationService
                                            .unsubscribeKelas();
                                        setState(() => _isSubscribed = false);
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                                'Unsubscribe topic kelas'),
                                          ),
                                        );
                                      },
                                child: const Text('Unsubscribe'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
