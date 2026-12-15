import 'package:supabase_flutter/supabase_flutter.dart';

class OrganizerDashboardStats {
  final int registrants;
  final int attendees;
  final int pendingPayments;

  const OrganizerDashboardStats({
    required this.registrants,
    required this.attendees,
    required this.pendingPayments,
  });
}

class OrganizerDashboardService {
  final SupabaseClient _client = Supabase.instance.client;

  // The seminar list comes from OrganizerSeminarService.getMySeminars(),
  // including completed seminars. Existing Supabase RLS still applies.
  Future<OrganizerDashboardStats> getStats(
    List<Map<String, dynamic>> seminars,
  ) async {
    final seminarIds = <int>{};
    final paidSeminarIds = <int>{};
    for (final seminar in seminars) {
      final id = int.tryParse(seminar['seminar_id'].toString());
      if (id == null) continue;
      seminarIds.add(id);
      if ((num.tryParse(seminar['price'].toString()) ?? 0) > 0) {
        paidSeminarIds.add(id);
      }
    }

    var registrants = 0;
    var attendees = 0;
    var pendingPayments = 0;
    final ids = seminarIds.toList();
    const pageSize = 100;

    // Batch IDs and page registration results to avoid the default row limit.
    for (var start = 0; start < ids.length; start += pageSize) {
      final end = start + pageSize < ids.length
          ? start + pageSize
          : ids.length;
      final batch = ids.sublist(start, end);
      var offset = 0;
      while (true) {
        final registrations = await _client
            .from('registrations')
            .select('registration_id, seminar_id, attendance_status, payment_status')
            .inFilter('seminar_id', batch)
            .eq('registration_status', 'registered')
            .order('registration_id')
            .range(offset, offset + pageSize - 1);

        registrants += registrations.length;
        final pendingIds = <int>[];
        for (final row in registrations) {
          if (row['attendance_status'] == 'attended') attendees++;
          final seminarId = int.tryParse(row['seminar_id'].toString());
          final registrationId = int.tryParse(row['registration_id'].toString());
          if (registrationId != null &&
              paidSeminarIds.contains(seminarId) &&
              row['payment_status'] != 'paid') {
            pendingIds.add(registrationId);
          }
        }
        if (pendingIds.isNotEmpty) {
          // Count participants awaiting review, not the number of proof files.
          final awaitingReview = <int>{};
          var paymentOffset = 0;
          while (true) {
            final payments = await _client
                .from('payments')
                .select('payment_id, registration_id, payment_proof')
                .inFilter('registration_id', pendingIds)
                .eq('verification_status', 'pending')
                .order('payment_id')
                .range(paymentOffset, paymentOffset + pageSize - 1);
            for (final payment in payments) {
              final id = int.tryParse(payment['registration_id'].toString());
              final proof = payment['payment_proof']?.toString().trim() ?? '';
              if (id != null && proof.isNotEmpty) awaitingReview.add(id);
            }
            if (payments.length < pageSize) break;
            paymentOffset += pageSize;
          }
          pendingPayments += awaitingReview.length;
        }
        if (registrations.length < pageSize) break;
        offset += pageSize;
      }
    }

    return OrganizerDashboardStats(
      registrants: registrants,
      attendees: attendees,
      pendingPayments: pendingPayments,
    );
  }
}
