import 'package:flutter/material.dart';

import 'api_service.dart';
import 'models.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _nimController = TextEditingController();
  final _prodiController = TextEditingController();
  final _angkatanController = TextEditingController();
  final _phoneController = TextEditingController();

  final _api = ApiService();
  Map<String, String> _fieldErrors = {};
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final profile = await _api.getProfile();
      if (!mounted) return;
      setState(() {
        _emailController.text = profile.email ?? '';
        _nameController.text = profile.name ?? '';
        _nimController.text = profile.nim ?? '';
        _prodiController.text = profile.prodi ?? '';
        _angkatanController.text =
            profile.angkatan == null ? '' : profile.angkatan.toString();
        _phoneController.text = profile.phone ?? '';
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

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _fieldErrors = {};
    });
    final angkatanText = _angkatanController.text.trim();
    final body = <String, dynamic>{
      'name': _nameController.text.trim(),
      'nim': _nimController.text.trim(),
      'prodi': _prodiController.text.trim(),
      'angkatan':
          angkatanText.isEmpty ? null : int.tryParse(angkatanText),
      'phone': _phoneController.text.trim(),
    };
    if (angkatanText.isNotEmpty && body['angkatan'] == null) {
      setState(() {
        _fieldErrors = {'angkatan': 'Angkatan harus tahun, contoh 2024'};
        _saving = false;
      });
      return;
    }
    try {
      await _api.updateProfile(body);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil disimpan')),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _fieldErrors = e.errors;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    _nimController.dispose();
    _prodiController.dispose();
    _angkatanController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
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
                          onPressed: _loadProfile,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _emailController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.email),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: 'Nama',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.person),
                          errorText: _fieldErrors['name'],
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nimController,
                        decoration: InputDecoration(
                          labelText: 'NIM',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.badge),
                          errorText: _fieldErrors['nim'],
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _prodiController,
                        decoration: InputDecoration(
                          labelText: 'Prodi',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.school),
                          errorText: _fieldErrors['prodi'],
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _angkatanController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Angkatan',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.calendar_today),
                          errorText: _fieldErrors['angkatan'],
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: 'No. HP',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.phone),
                          errorText: _fieldErrors['phone'],
                        ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2),
                              )
                            : const Text('Simpan'),
                      ),
                    ],
                  ),
                ),
    );
  }
}
