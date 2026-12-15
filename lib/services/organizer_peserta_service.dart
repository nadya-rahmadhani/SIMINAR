
import 'package:supabase_flutter/supabase_flutter.dart';

import 'organizer_seminar_service.dart';

class OrganizerPesertaService {
  final SupabaseClient _client;
  late final OrganizerSeminarService _seminarService;

  OrganizerPesertaService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client {
    _seminarService = OrganizerSeminarService(client: _client);
  }

  // =====================================================
  // 1. SEMINAR MILIK ORGANIZER + JUMLAH PESERTA
  // =====================================================

  Future<List<Map<String, dynamic>>> getMySeminarsWithParticipantCounts() async {
    final seminars = await _seminarService.getMySeminars();

    if (seminars.isEmpty) return [];

    final seminarIds = seminars
        .map((e) => _toInt(e['seminar_id']))
        .whereType<int>()
        .toList();

    if (seminarIds.isEmpty) return [];

    final registrations = await _client
        .from('registrations')
        .select('seminar_id, registration_id')
        .inFilter('seminar_id', seminarIds)
        .neq('registration_status', 'cancelled');

    final counts = <int, int>{};

    for (final row in registrations) {
      final id = _toInt(row['seminar_id']);

      if (id != null) {
        counts[id] = (counts[id] ?? 0) + 1;
      }
    }

    return seminars.map((seminar) {
      final id = _toInt(seminar['seminar_id']);

      return {
        ...seminar,
        'participant_count': id == null ? 0 : (counts[id] ?? 0),
      };
    }).toList();
  }

  // =====================================================
  // 2. AMBIL PESERTA BERDASARKAN SEMINAR
  // =====================================================

  Future<List<Map<String, dynamic>>> getParticipants(
    int seminarId,
  ) async {
    if (seminarId <= 0) {
      throw Exception('ID seminar tidak valid.');
    }

    // Ambil pendaftaran seminar.
    final registrationResponse = await _client
        .from('registrations')
        .select('''
          registration_id,
          user_id,
          seminar_id,
          registration_date,
          registration_status,
          payment_status,
          attendance_status,
          created_at
        ''')
        .eq('seminar_id', seminarId)
        .neq('registration_status', 'cancelled')
        .order('created_at', ascending: false);

    final registrations =
        List<Map<String, dynamic>>.from(registrationResponse);

    if (registrations.isEmpty) return [];

    // Kumpulkan ID peserta dan pendaftaran.
    final userIds = registrations
        .map((e) => e['user_id'].toString())
        .toSet()
        .toList();

    final registrationIds = registrations
        .map((e) => _toInt(e['registration_id']))
        .whereType<int>()
        .toList();

    // Ambil identitas peserta.
    final userResponse = await _client
        .from('users')
        .select('''
          user_id,
          full_name,
          email,
          phone_number,
          profile_picture
        ''')
        .inFilter('user_id', userIds);

    final users = List<Map<String, dynamic>>.from(userResponse);

    final usersById = {
      for (final user in users)
        user['user_id'].toString(): user,
    };

    // Ambil informasi pembayaran.
    final paymentResponse = await _client
        .from('payments')
        .select('''
          payment_id,
          registration_id,
          payment_method,
          amount,
          payment_date,
          verification_status,
          verified_at,
          rejection_reason
        ''')
        .inFilter('registration_id', registrationIds);

    final payments = List<Map<String, dynamic>>.from(paymentResponse);

    final paymentsByRegistrationId = <int, Map<String, dynamic>>{};

    for (final payment in payments) {
      final id = _toInt(payment['registration_id']);

      if (id != null) {
        paymentsByRegistrationId[id] = payment;
      }
    }

    // Gabungkan seluruh data.
    return registrations.map((registration) {
      final user = usersById[registration['user_id'].toString()];

      final registrationId =
          _toInt(registration['registration_id']);

      final payment = registrationId == null
          ? null
          : paymentsByRegistrationId[registrationId];

      return {
        ...registration,

        'participant_name':
            user?['full_name']?.toString() ?? 'Nama tidak tersedia',

        'participant_email':
            user?['email']?.toString() ?? '-',

        'participant_phone':
            user?['phone_number']?.toString() ?? '-',

        'participant_picture':
            user?['profile_picture']?.toString(),

        'payment_id': payment?['payment_id'],
        'verification_status': payment?['verification_status'],
        'payment_method': payment?['payment_method'],
        'amount': payment?['amount'],
        'payment_date': payment?['payment_date'],
        'verified_at': payment?['verified_at'],
        'rejection_reason': payment?['rejection_reason'],
      };
    }).toList();
  }

  // =====================================================
  // 3. KLASIFIKASI PEMBAYARAN
  // =====================================================

  static bool isVerified(Map<String, dynamic> participant) {
    final paymentStatus =
        participant['payment_status']?.toString().toLowerCase();

    final verificationStatus =
        participant['verification_status']?.toString().toLowerCase();

    // Seminar gratis juga berstatus paid tanpa record payments.
    return paymentStatus == 'paid' ||
        verificationStatus == 'verified';
  }

  static bool isPending(Map<String, dynamic> participant) {
    final paymentStatus =
        participant['payment_status']?.toString().toLowerCase();

    final verificationStatus =
        participant['verification_status']?.toString().toLowerCase();

    return paymentStatus == 'pending' ||
        verificationStatus == 'pending';
  }

  static bool isUnpaid(Map<String, dynamic> participant) {
    return participant['payment_status']
            ?.toString()
            .toLowerCase() ==
        'unpaid';
  }

  static String paymentLabel(Map<String, dynamic> participant) {
    if (isVerified(participant)) return 'Terverifikasi';
    if (isPending(participant)) return 'Menunggu verifikasi';
    if (isUnpaid(participant)) return 'Belum bayar';

    final status =
        participant['payment_status']?.toString().toLowerCase();

    if (status == 'failed' || status == 'rejected') {
      return 'Ditolak';
    }

    return 'Belum diketahui';
  }

  // =====================================================
  // 4. KLASIFIKASI KEHADIRAN
  // =====================================================

  // Simpan absensi melalui RPC yang memvalidasi pemilik seminar.
  
Future<String> updateAttendance({
  required int registrationId,
  required int seminarId,
  required String attendanceStatus,
}) async {
  if (registrationId <= 0 || seminarId <= 0) {
    throw ArgumentError('ID pendaftaran atau seminar tidak valid.');
  }

  if (!{'attended', 'absent'}.contains(attendanceStatus)) {
    throw ArgumentError('Status kehadiran tidak valid.');
  }

  final result = await _client.rpc(
    'organizer_set_attendance',
    params: {
      'p_registration_id': registrationId,
      'p_seminar_id': seminarId,
      'p_attendance_status': attendanceStatus,
    },
  );

  if (result != attendanceStatus) {
    throw StateError('Status kehadiran gagal disimpan.');
  }

  // Buat sertifikat otomatis setelah peserta dinyatakan hadir.
  if (attendanceStatus == 'attended') {
    try {
      await _client.functions.invoke(
        'generate-certificate',
        body: {
          'registration_id': registrationId,
          'seminar_id': seminarId,
        },
      );
    } catch (e) {
      throw Exception(
        'Absensi berhasil disimpan, tetapi sertifikat gagal dibuat: $e',
      );
    }
  }

  return attendanceStatus;
}

  static bool isPresent(Map<String, dynamic> participant) {
    final status = participant['attendance_status']
            ?.toString()
            .toLowerCase()
            .replaceAll('-', '_')
            .replaceAll(' ', '_') ??
        '';

    return {
      'present',
      'attended',
      'hadir',
      'checked_in',
      'checkedin',
    }.contains(status);
  }

  static String attendanceLabel(Map<String, dynamic> participant) {
    final status = participant['attendance_status']
            ?.toString()
            .toLowerCase() ??
        '';

    if (isPresent(participant)) return 'Hadir';

    if (status == 'not_checked') return 'Belum dicek';

    if (status == 'absent') return 'Alfa';

    return status.isEmpty ? 'Belum dicek' : status;
  }

  // =====================================================
  // 5. HELPER
  // =====================================================

  static int? _toInt(dynamic value) {
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '');
  }
}
