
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
        .select('notification_id')
        .eq('user_id', _userId)
        .eq('is_read', false);

    return response.length;
  }

  // Menandai satu notifikasi sebagai sudah dibaca.
  Future<void> markAsRead(int notificationId) async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('notification_id', notificationId)
        .eq('user_id', _userId);
  }

  // Menandai seluruh notifikasi sebagai sudah dibaca.
  Future<void> markAllAsRead() async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', _userId)
        .eq('is_read', false);
  }
}