import 'package:flutter_test/flutter_test.dart';

import 'package:meet8/models/app_notification.dart';
import 'package:meet8/models/user_profile.dart';

void main() {
  group('UserProfile.fromJson', () {
    test('parses full profile json', () {
      final profile = UserProfile.fromJson({
        'id': 6,
        'firebase_uid': 'uid-123',
        'email': 'mr0031689@gmail.com',
        'name': 'Muhamad Rayhan',
        'nim': '1124160206',
        'prodi': 'Teknik Informatika',
        'angkatan': 2024,
        'phone': '081234567890',
        'role': 'mahasiswa',
        'is_active': 1,
        'last_login_at': '2026-12-07T13:32:55',
      });

      expect(profile.id, 6);
      expect(profile.firebaseUid, 'uid-123');
      expect(profile.email, 'mr0031689@gmail.com');
      expect(profile.name, 'Muhamad Rayhan');
      expect(profile.nim, '1124160206');
      expect(profile.prodi, 'Teknik Informatika');
      expect(profile.angkatan, 2024);
      expect(profile.phone, '081234567890');
      expect(profile.role, 'mahasiswa');
      expect(profile.isActive, isTrue);
      expect(profile.lastLoginAt, DateTime(2026, 12, 7, 13, 32, 55));
      expect(profile.displayName, 'Muhamad Rayhan');
    });

    test('handles missing optional fields', () {
      final profile = UserProfile.fromJson({
        'email': 'anon@kampus.ac.id',
      });

      expect(profile.id, isNull);
      expect(profile.name, isNull);
      expect(profile.nim, isNull);
      expect(profile.angkatan, isNull);
      expect(profile.isActive, isTrue);
      expect(profile.displayName, 'anon@kampus.ac.id');
    });

    test('displayName falls back to Pengguna without name or email', () {
      final profile = UserProfile.fromJson({});
      expect(profile.displayName, 'Pengguna');
    });
  });

  group('AppNotification.fromJson', () {
    test('parses notification json', () {
      final notif = AppNotification.fromJson({
        'id': 3,
        'title': 'Halo Mahasiswa',
        'body': 'Notifikasi dari Web Admin',
        'target_type': 'prodi',
        'data': {'kategori': 'pengumuman'},
        'created_at': '2026-12-07T14:19:00',
        'is_read': 0,
      });

      expect(notif.id, 3);
      expect(notif.title, 'Halo Mahasiswa');
      expect(notif.body, 'Notifikasi dari Web Admin');
      expect(notif.targetType, 'prodi');
      expect(notif.data['kategori'], 'pengumuman');
      expect(notif.isRead, isFalse);
      expect(notif.readAt, isNull);
    });

    test('copyWith marks notification as read', () {
      final notif = AppNotification.fromJson({
        'id': 3,
        'title': 'Halo Mahasiswa',
        'is_read': 0,
      });
      final readAt = DateTime(2026, 12, 7, 15, 0, 0);
      final read = notif.copyWith(isRead: true, readAt: readAt);

      expect(read.isRead, isTrue);
      expect(read.readAt, readAt);
      expect(read.id, 3);
      expect(read.title, 'Halo Mahasiswa');
      expect(notif.isRead, isFalse);
    });
  });
}
