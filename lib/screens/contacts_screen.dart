import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api_service.dart';
import '../models/chat.dart';
import '../widget/chat_widgets.dart';
import 'chat_room_screen.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final ApiService _api = ApiService();

  late Future<List<ChatUser>> _future;
  Timer? _debounce;
  String _search = '';
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _future = _api.getContacts();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearch(String text) {
    _search = text.trim();
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () {
        if (!mounted) return;
        setState(() {
          _future = _api.getContacts(search: _search);
        });
      },
    );
  }

  void _reload() {
    setState(() {
      _future = _api.getContacts(search: _search);
    });
  }

  Future<void> _start(ChatUser user) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final chat = await _api.openChat(user.id);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ChatRoomScreen(
            chatId: chat.id,
            title: chat.title,
            avatarSeed: user.id,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuka chat: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _opening = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: ChatColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Pilih kontak'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: _onSearch,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Cari nama, email, atau NIM',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          if (_opening) const LinearProgressIndicator(),
          Expanded(
            child: FutureBuilder<List<ChatUser>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            snapshot.error.toString(),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _reload,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final users = snapshot.data ?? const <ChatUser>[];
                if (users.isEmpty) {
                  return const Center(
                    child: Text('Kontak tidak ditemukan'),
                  );
                }

                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (_, index) {
                    final user = users[index];
                    final info = [user.nim, user.prodi]
                        .whereType<String>()
                        .where((value) => value.trim().isNotEmpty)
                        .join(' • ');
                    return ListTile(
                      leading: ChatAvatar(
                        name: user.displayName,
                        seed: user.id,
                      ),
                      title: Text(
                        user.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        info.isEmpty ? user.email : info,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: user.role == 'mahasiswa'
                          ? null
                          : Chip(
                              label: Text(user.role),
                              visualDensity: VisualDensity.compact,
                            ),
                      onTap: _opening ? null : () => _start(user),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
