import 'package:flutter_test/flutter_test.dart';
import 'package:meet8/models/chat.dart';
import 'package:meet8/widget/chat_format.dart';

void main() {
  group('ChatUser', () {
    test('fromJson membaca field kontak', () {
      final user = ChatUser.fromJson({
        'id': 2,
        'name': 'Sari Dewi',
        'email': 'sari@kampus.ac.id',
        'nim': '2301002',
        'prodi': 'Teknik Informatika',
        'role': 'mahasiswa',
        'photo_url': null,
      });
      expect(user.id, 2);
      expect(user.displayName, 'Sari Dewi');
      expect(user.nim, '2301002');
      expect(user.photoUrl, isNull);
    });

    test('displayName memakai email lalu Pengguna', () {
      final tanpaNama = ChatUser.fromJson({
        'id': '3',
        'name': '',
        'email': 'budi@kampus.ac.id',
      });
      final kosong = ChatUser.fromJson({'id': 4, 'email': ''});
      expect(tanpaNama.id, 3);
      expect(tanpaNama.name, isNull);
      expect(tanpaNama.displayName, 'budi@kampus.ac.id');
      expect(tanpaNama.role, 'mahasiswa');
      expect(kosong.displayName, 'Pengguna');
    });
  });

  group('ChatMessage', () {
    final json = {
      'id': 12,
      'conversation_id': 3,
      'sender_id': 6,
      'sender_name': 'Ani',
      'body': 'Halo 👋',
      'client_id': 'abc-1',
      'created_at': '2026-12-21T14:05:00',
      'is_mine': true,
    };

    test('fromJson membaca semua field', () {
      final message = ChatMessage.fromJson(json);
      expect(message.id, 12);
      expect(message.conversationId, 3);
      expect(message.senderId, 6);
      expect(message.senderName, 'Ani');
      expect(message.body, 'Halo 👋');
      expect(message.clientId, 'abc-1');
      expect(message.isMine, isTrue);
      expect(message.createdAt, DateTime(2026, 12, 21, 14, 5));
    });

    test('status centang dihitung dari progres lawan', () {
      final message = ChatMessage.fromJson(json);
      expect(
        message.statusWith(deliveredUpTo: 0, readUpTo: 0),
        MessageStatus.sent,
      );
      expect(
        message.statusWith(deliveredUpTo: 12, readUpTo: 0),
        MessageStatus.delivered,
      );
      expect(
        message.statusWith(deliveredUpTo: 20, readUpTo: 15),
        MessageStatus.read,
      );
    });

    test('pesan pending dan gagal mempertahankan clientId', () {
      final pending = ChatMessage.pending(
        conversationId: 3,
        body: 'Halo',
        clientId: 'c1',
      );
      expect(pending.id, isNull);
      expect(pending.isMine, isTrue);
      expect(
        pending.statusWith(deliveredUpTo: 99, readUpTo: 99),
        MessageStatus.sending,
      );
      final failed = pending.copyWith(localStatus: MessageStatus.failed);
      expect(
        failed.statusWith(deliveredUpTo: 0, readUpTo: 0),
        MessageStatus.failed,
      );
      expect(failed.clientId, 'c1');
      expect(failed.body, 'Halo');
    });
  });

  group('Conversation', () {
    test('fromJson membaca peer, pesan terakhir, dan belum dibaca', () {
      final conversation = Conversation.fromJson({
        'id': 3,
        'type': 'private',
        'title': 'Sari Dewi',
        'peer': {
          'id': 2,
          'name': 'Sari Dewi',
          'email': 'sari@kampus.ac.id',
          'role': 'mahasiswa',
        },
        'member_count': 2,
        'last_message': {
          'id': 40,
          'conversation_id': 3,
          'sender_id': 1,
          'body': 'Oke',
          'client_id': null,
          'created_at': '2026-12-21T09:00:00',
          'is_mine': true,
        },
        'unread_count': 2,
        'delivered_up_to': 40,
        'read_up_to': 39,
      });
      expect(conversation.peer!.displayName, 'Sari Dewi');
      expect(conversation.memberCount, 2);
      expect(conversation.unreadCount, 2);
      expect(conversation.lastMessage!.body, 'Oke');
      expect(conversation.lastMessageStatus, MessageStatus.delivered);
    });

    test('status pesan terakhir kosong bila pesan bukan milik sendiri', () {
      final conversation = Conversation.fromJson({
        'id': 4,
        'type': 'private',
        'title': 'Budi',
        'last_message': {
          'id': 41,
          'conversation_id': 4,
          'sender_id': 2,
          'body': 'Hai',
          'created_at': '2026-12-21T09:10:00',
          'is_mine': false,
        },
        'unread_count': 1,
        'delivered_up_to': 41,
        'read_up_to': 41,
      });
      expect(conversation.peer, isNull);
      expect(conversation.lastMessageStatus, isNull);
    });
  });

  group('format waktu', () {
    final now = DateTime(2026, 12, 21, 15, 0);

    test('formatJam memakai dua digit', () {
      expect(formatJam(DateTime(2026, 12, 21, 9, 5)), '09:05');
      expect(formatJam(DateTime(2026, 12, 21, 23, 59)), '23:59');
    });

    test('daftar chat menampilkan jam, Kemarin, atau tanggal', () {
      expect(formatWaktuDaftar(DateTime(2026, 12, 21, 9, 5), now: now), '09:05');
      expect(formatWaktuDaftar(DateTime(2026, 12, 20, 23, 0), now: now), 'Kemarin');
      expect(formatWaktuDaftar(DateTime(2026, 12, 1, 8, 0), now: now), '01/12/26');
    });

    test('label tanggal menampilkan Hari ini, Kemarin, atau tanggal lengkap', () {
      expect(formatLabelTanggal(DateTime(2026, 12, 21), now: now), 'Hari ini');
      expect(formatLabelTanggal(DateTime(2026, 12, 20), now: now), 'Kemarin');
      expect(formatLabelTanggal(DateTime(2026, 8, 17), now: now), '17 Agustus 2026');
    });

    test('hariSama membandingkan tanggal saja', () {
      expect(
        hariSama(DateTime(2026, 12, 21, 1), DateTime(2026, 12, 21, 23)),
        isTrue,
      );
      expect(
        hariSama(DateTime(2026, 12, 21), DateTime(2026, 12, 22)),
        isFalse,
      );
    });
  });
}
