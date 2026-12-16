import 'package:supabase_flutter/supabase_flutter.dart';


class ReportedSeminar {
  final int? seminarId;
  final String title;
  final String poster;
  final List<int> reportIds;
  final List<String> reasons;
  final List<String> reporters;
  final List<String> details;

  const ReportedSeminar({
    required this.seminarId,
    required this.title,
    required this.poster,
    required this.reportIds,
    required this.reasons,
    required this.reporters,
    required this.details,
  });

  String get mainReason {
    final unique = reasons.toSet().toList();
    if (unique.isEmpty) return details.isNotEmpty ? details.first : '-';
    if (unique.length == 1) {
      if (unique.first == 'Lainnya' && details.isNotEmpty) {
        return 'Lainnya: ${details.first}';
      }
      return unique.first;
    }
    return '${unique.first} +${unique.length - 1} alasan lain';
  }
}

class PendingOrganizer {
  final int id;
  final String name;
  final String description;
  final String document;
  final String applicant;
  final String email;

  const PendingOrganizer({
    required this.id,
    required this.name,
    required this.description,
    required this.document,
    required this.applicant,
    required this.email,
  });
}

class AdminModerationService {
  static SupabaseClient get _client => Supabase.instance.client;

 
  static Future<List<ReportedSeminar>> fetchReportedSeminars() async {
    final rows = await _client
        .from('reports')
        .select(
          'report_id, seminar_id, report_reason, report_description, '
          'seminars(title, poster), users!reports_user_id_fkey(full_name)',
        )
        .inFilter('report_status', ['pending', 'reviewed'])
        .order('reported_at', ascending: false);

    final groups = <Object, List<Map<String, dynamic>>>{};
    for (final raw in rows) {
      final row = Map<String, dynamic>.from(raw);
      final key = row['seminar_id'] ?? 'report-${row['report_id']}';
      groups.putIfAbsent(key, () => []).add(row);
    }

    return groups.values.map((items) {
      final first = items.first;
      final seminar = first['seminars'] as Map<String, dynamic>?;
      return ReportedSeminar(
        seminarId: (first['seminar_id'] as num?)?.toInt(),
        title: seminar?['title']?.toString() ?? 'Seminar tidak tersedia',
        poster: seminar?['poster']?.toString() ?? '',
        reportIds: [for (final r in items) (r['report_id'] as num).toInt()],
        reasons: [
          for (final r in items)
            if ((r['report_reason']?.toString() ?? '').isNotEmpty)
              r['report_reason'].toString(),
        ],
        reporters: [
          for (final r in items)
            ((r['users'] as Map<String, dynamic>?)?['full_name'] ?? '-')
                .toString(),
        ],
        details: [
          for (final r in items)
            if ((r['report_description']?.toString() ?? '').isNotEmpty)
              r['report_description'].toString(),
        ],
      );
    }).toList();
  }

  static Future<void> _review(
    List<int> reportIds,
    String status,
    String notes, {
    bool cancelSeminar = false,
  }) async {
    for (var i = 0; i < reportIds.length; i++) {
      await _client.rpc(
        'admin_review_report',
        params: {
          'p_report_id': reportIds[i],
          'p_status': status,
          'p_notes': notes,
          'p_cancel_seminar': cancelSeminar && i == 0,
        },
      );
    }
  }

  static Future<void> keep(ReportedSeminar item, {String? notes}) async {
    await _review(
      item.reportIds,
      'rejected',
      notes?.trim().isNotEmpty == true
          ? notes!.trim()
          : 'Postingan ditinjau dan dipertahankan oleh admin.',
    );
  }


  static Future<bool> delete(
    ReportedSeminar item, {
    String? notes,
  }) async {
    if (item.reportIds.isEmpty) {
      throw Exception('Laporan tidak ditemukan.');
    }

    await _client.rpc(
      'siminar_admin_remove_post',
      params: {
        'p_report_ids': item.reportIds,
        'p_notes': notes?.trim().isNotEmpty == true
            ? notes!.trim()
            : 'Postingan dihapus oleh admin karena melanggar ketentuan.',
      },
    );

    return true;
  }


  static Future<List<PendingOrganizer>> fetchPendingOrganizers() async {
    final rows = await _client
        .from('organizer_profiles')
        .select(
          'organizer_id, organization_name, organization_description, '
          'verification_document, users(full_name, email)',
        )
        .eq('verification_status', 'pending')
        .order('created_at');

    return [
      for (final row in rows)
        PendingOrganizer(
          id: (row['organizer_id'] as num).toInt(),
          name: row['organization_name']?.toString() ?? '-',
          description: row['organization_description']?.toString() ?? '-',
          document: row['verification_document']?.toString() ?? '',
          applicant:
              (row['users'] as Map<String, dynamic>?)?['full_name']
                  ?.toString() ??
              '-',
          email:
              (row['users'] as Map<String, dynamic>?)?['email']?.toString() ??
              '-',
        ),
    ];
  }

  static Future<void> reviewOrganizer(
    int id, {
    required bool approve,
    String? reason,
  }) async {
    await _client.rpc(
      'admin_review_organizer',
      params: {'p_organizer_id': id, 'p_approve': approve, 'p_reason': ?reason},
    );
  }
}
