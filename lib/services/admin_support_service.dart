import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_activity_service.dart';
import 'support_service.dart';

class AdminTicket {
  final SupportTicket ticket;
  final String userId;
  final String userName;

  const AdminTicket({
    required this.ticket,
    required this.userId,
    required this.userName,
  });
}

class AdminSupportService {
  static SupabaseClient get _client => Supabase.instance.client;

  static const statuses = ['open', 'in_progress', 'resolved', 'closed'];

  static Future<List<AdminTicket>> fetchTickets() async {
    final rows = await _client
        .from('support_tickets')
        .select(
          'ticket_id, user_id, category, subject, description, status, '
          'admin_reply, created_at, updated_at',
        )
        .order('created_at', ascending: false)
        .limit(200);

    final userIds = {
      for (final r in rows)
        if (r['user_id'] != null) r['user_id'].toString(),
    }.toList();

    final names = <String, String>{};
    if (userIds.isNotEmpty) {
      try {
        final users = await _client
            .from('users')
            .select('user_id, full_name, username')
            .inFilter('user_id', userIds);
        for (final u in users) {
          final name = (u['full_name'] ?? u['username'] ?? '').toString();
          if (name.isNotEmpty) names[u['user_id'].toString()] = name;
        }
      } catch (_) {
      }
    }

    final tickets = [
      for (final r in rows)
        AdminTicket(
          ticket: SupportTicket.fromMap(Map<String, dynamic>.from(r)),
          userId: r['user_id']?.toString() ?? '',
          userName: names[r['user_id']?.toString()] ?? 'Pengguna',
        ),
    ];

    int rank(String s) => switch (s) {
      'open' => 0,
      'in_progress' => 1,
      'resolved' => 2,
      _ => 3,
    };
    tickets.sort((a, b) {
      final byStatus = rank(a.ticket.status).compareTo(rank(b.ticket.status));
      if (byStatus != 0) return byStatus;
      return b.ticket.createdAt.compareTo(a.ticket.createdAt);
    });
    return tickets;
  }

  static Future<void> respond({
    required AdminTicket item,
    required String reply,
    required String status,
  }) async {
    await _client.rpc(
      'admin_reply_ticket',
      params: {
        'p_ticket_id': item.ticket.id,
        'p_reply': reply.trim(),
        'p_status': status,
      },
    );

    try {
      await AdminActivityService.log(
        activityType: 'respond_ticket',
        description: 'Menanggapi pengaduan "${item.ticket.subject}"',
        referenceType: 'support_ticket',
        referenceId: null,
      );
    } catch (_) {}
  }
}
