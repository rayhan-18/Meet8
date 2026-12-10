import 'package:flutter/material.dart';

import '../api/api_service.dart';
import '../models/user_profile.dart';
import 'profile_screen.dart';

class UserInfoScreen extends StatefulWidget {
  const UserInfoScreen({super.key});

  @override
  State<UserInfoScreen> createState() => _UserInfoScreenState();
}

class _UserInfoScreenState extends State<UserInfoScreen> {
  final _api = ApiService();
  late Future<UserProfile> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = _api.getProfile();
  }

  Future<void> _refresh() async {
    setState(() {
      _profileFuture = _api.getProfile();
    });
    await _profileFuture;
  }

  Future<void> _editProfile() async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
    if (updated == true && mounted) {
      await _refresh();
    }
  }

  String _value(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? '-' : text;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Info Pengguna'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
            onPressed: _refresh,
          ),
        ],
      ),
      body: FutureBuilder<UserProfile>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      'Profil backend belum bisa dimuat: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }
          final profile = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const CircleAvatar(
                  radius: 40,
                  child: Icon(Icons.person, size: 40),
                ),
                const SizedBox(height: 16),
                Text(
                  profile.displayName,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                _InfoTile(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: _value(profile.email),
                ),
                _InfoTile(
                  icon: Icons.badge_outlined,
                  label: 'NIM',
                  value: _value(profile.nim),
                ),
                _InfoTile(
                  icon: Icons.school_outlined,
                  label: 'Program Studi',
                  value: _value(profile.prodi),
                ),
                _InfoTile(
                  icon: Icons.calendar_today_outlined,
                  label: 'Angkatan',
                  value: _value(profile.angkatan),
                ),
                _InfoTile(
                  icon: Icons.phone_outlined,
                  label: 'Nomor Telepon',
                  value: _value(profile.phone),
                ),
                _InfoTile(
                  icon: Icons.verified_user_outlined,
                  label: 'Role',
                  value: _value(profile.role),
                ),
                _InfoTile(
                  icon: Icons.check_circle_outline,
                  label: 'Status Akun',
                  value: profile.isActive ? 'Aktif' : 'Tidak aktif',
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _editProfile,
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit Profil'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        subtitle: Text(value),
      ),
    );
  }
}
