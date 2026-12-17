
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppNotification {
  final int id;
  final String title;
  final String message;
  final String type;
  final int? referenceId;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.referenceId,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromMap(Map<String, dynamic> json) {
    return AppNotification(
      id: (json['notification_id'] as num).toInt(),
      title: json['title']?.toString() ?? 'Notifikasi',
      message: json['message']?.toString() ?? '',
      type: json['notification_type']?.toString() ?? 'general',
      referenceId: json['reference_id'] == null
          ? null
          : (json['reference_id'] as num).toInt(),
      isRead: json['is_read'] == true,
      createdAt: DateTime.parse(
        json['created_at'].toString(),
      ).toLocal(),
    );
  }
}

class NotificationService {
  final SupabaseClient _client = Supabase.instance.client;

  /// Jumlah notifikasi belum dibaca yang dipakai bersama oleh semua halaman,
  /// sehingga badge merah selalu seragam di setiap tab/halaman.
  static final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);

  /// Ambil ulang jumlah notifikasi belum dibaca lalu perbarui semua badge.
  static Future<void> refreshUnreadCount() async {
    try {
      unreadCount.value = await NotificationService().getUnreadCount();
    } catch (_) {
      // Abaikan: badge tetap menampilkan nilai terakhir.
    }
  }

  String get _userId {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Sesi login tidak tersedia.');
    }

    return user.id;
  }

  // Mengambil notifikasi milik pengguna yang sedang login.
  Future<List<AppNotification>> getMyNotifications() async {
    final response = await _client
        .from('notifications')
        .select('''
          notification_id,
          user_id,
          title,
          message,
          notification_type,
          reference_id,
          is_read,
          created_at
        ''')
        .eq('user_id', _userId)
        .order('created_at', ascending: false)
        .limit(100);

    return response
        .map(
          (row) => AppNotification.fromMap(
            Map<String, dynamic>.from(row),
          ),
        )
        .toList();
  }

  // Menghitung notifikasi yang belum dibaca.
  Future<int> getUnreadCount() async {
    final response = await _client
        .from('notifications')
        .select('notification_id, is_read')
        .eq('user_id', _userId);

    // Sama seperti homepage: yang bukan true (false/null) dianggap belum dibaca.
    return response.where((e) => e['is_read'] != true).length;
  }

  // Menandai satu notifikasi sebagai sudah dibaca.
  Future<void> markAsRead(int notificationId) async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('notification_id', notificationId)
        .eq('user_id', _userId);
    await refreshUnreadCount();
  }


  Future<void> markAllAsRead() async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', _userId)
        .or('is_read.is.null,is_read.eq.false');
    await refreshUnreadCount();
  }
}