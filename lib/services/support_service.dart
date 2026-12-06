
import 'package:supabase_flutter/supabase_flutter.dart';

class SupportTicket {
  final String id;
  final String category;
  final String subject;
  final String description;
  final String status;
  final String? adminReply;
  final DateTime createdAt;

  const SupportTicket({
    required this.id,
    required this.category,
    required this.subject,
    required this.description,
    required this.status,
    required this.adminReply,
    required this.createdAt,
  });

  factory SupportTicket.fromMap(Map<String, dynamic> json) {
    return SupportTicket(
      id: json['ticket_id'].toString(),
      category: json['category']?.toString() ?? 'other',
      subject: json['subject']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'open',
      adminReply: json['admin_reply']?.toString(),
      createdAt: DateTime.parse(
        json['created_at'].toString(),
      ).toLocal(),
    );
  }
}

class SupportService {
  static SupabaseClient get _client =>
      Supabase.instance.client;

  static String get _userId {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Sesi login tidak tersedia.');
    }

    return user.id;
  }

  // Mengambil riwayat pengaduan pengguna.
  static Future<List<SupportTicket>> getMyTickets() async {
    final response = await _client
        .from('support_tickets')
        .select('''
          ticket_id,
          user_id,
          category,
          subject,
          description,
          status,
          admin_reply,
          created_at,
          updated_at
        ''')
        .eq('user_id', _userId)
        .order('created_at', ascending: false)
        .limit(50);

    return response
        .map(
          (row) => SupportTicket.fromMap(
            Map<String, dynamic>.from(row),
          ),
        )
        .toList();
  }

  // Membuat pengaduan baru.
  static Future<void> createTicket({
    required String category,
    required String subject,
    required String description,
  }) async {
    await _client.from('support_tickets').insert({
      'user_id': _userId,
      'category': category,
      'subject': subject.trim(),
      'description': description.trim(),
    });
  }
}