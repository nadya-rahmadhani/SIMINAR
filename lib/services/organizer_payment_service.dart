import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OrganizerPaymentService {
  final SupabaseClient _client = Supabase.instance.client;

  static const String _bucketName = 'payment-proofs';

  // =====================================================
  // 1. AMBIL ID ORGANIZER
  // =====================================================

  Future<int> _getOrganizerId() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    final response = await _client
        .from('organizer_profiles')
        .select('organizer_id')
        .eq('user_id', user.id)
        .maybeSingle();

    if (response == null) {
      throw Exception(
        'Profil organizer belum tersedia. Silakan buka menu Kelola Seminar.',
      );
    }

    final organizerId = response['organizer_id'];

    if (organizerId == null) {
      throw Exception('ID organizer tidak ditemukan.');
    }

    return (organizerId as num).toInt();
  }

  // =====================================================
  // 2. AMBIL SELURUH PEMBAYARAN PENDING MILIK ORGANIZER
  // =====================================================

  Future<List<Map<String, dynamic>>> getPendingPayments() async {
    final organizerId = await _getOrganizerId();

    // Ambil seminar milik organizer
    final seminarResponse = await _client
        .from('seminars')
        .select('''
          seminar_id,
          organizer_id,
          title,
          poster,
          start_datetime,
          price
        ''')
        .eq('organizer_id', organizerId)
        .order('created_at', ascending: false);

    final seminars = List<Map<String, dynamic>>.from(seminarResponse);

    if (seminars.isEmpty) return [];

    final seminarIds = seminars
        .map((e) => (e['seminar_id'] as num).toInt())
        .toList();

    final seminarsById = <int, Map<String, dynamic>>{};

    for (final seminar in seminars) {
      final id = (seminar['seminar_id'] as num).toInt();
      seminarsById[id] = seminar;
    }

    // Ambil registrasi pada seminar milik organizer
    final registrationResponse = await _client
        .from('registrations')
        .select('''
          registration_id,
          seminar_id,
          user_id,
          registration_date,
          registration_status,
          payment_status
        ''')
        .inFilter('seminar_id', seminarIds);

    final registrations = List<Map<String, dynamic>>.from(registrationResponse);

    if (registrations.isEmpty) return [];

    final registrationsById = <int, Map<String, dynamic>>{};

    for (final registration in registrations) {
      final id = (registration['registration_id'] as num).toInt();
      registrationsById[id] = registration;
    }

    final registrationIds = registrationsById.keys.toList();

    // Ambil hanya pembayaran yang masih pending
    final paymentResponse = await _client
        .from('payments')
        .select('''
          payment_id,
          registration_id,
          payment_method,
          amount,
          payment_proof,
          payment_date,
          verification_status,
          verified_by,
          verified_at,
          rejection_reason,
          created_at
        ''')
        .inFilter('registration_id', registrationIds)
        .eq('verification_status', 'pending')
        .order('created_at', ascending: true);

    final payments = List<Map<String, dynamic>>.from(paymentResponse);

    if (payments.isEmpty) return [];

    // Ambil identitas peserta yang memiliki pembayaran pending
    final userIds = payments
        .map((payment) {
          final registrationId = (payment['registration_id'] as num).toInt();

          return registrationsById[registrationId]?['user_id']?.toString();
        })
        .whereType<String>()
        .toSet()
        .toList();

    final usersById = <String, Map<String, dynamic>>{};

    if (userIds.isNotEmpty) {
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

      for (final user in users) {
        final id = user['user_id']?.toString();

        if (id != null) {
          usersById[id] = user;
        }
      }
    }

    // Gabungkan data pembayaran, registrasi, peserta, dan seminar
    final result = <Map<String, dynamic>>[];

    for (final payment in payments) {
      final registrationId = (payment['registration_id'] as num).toInt();

      final registration = registrationsById[registrationId];

      if (registration == null) continue;

      final seminarId = (registration['seminar_id'] as num).toInt();

      final seminar = seminarsById[seminarId];

      if (seminar == null) continue;

      final userId = registration['user_id']?.toString();

      final participant = userId == null ? null : usersById[userId];

      final item = <String, dynamic>{
        ...payment,

        // Informasi registrasi
        'registration_id': registrationId,
        'registration_date': registration['registration_date'],
        'registration_status': registration['registration_status'],
        'payment_status': registration['payment_status'],

        // Informasi peserta
        'user_id': userId,
        'participant_name': participant?['full_name'] ?? 'Nama tidak tersedia',
        'participant_email': participant?['email'] ?? '-',
        'participant_phone': participant?['phone_number'] ?? '-',
        'participant_picture': participant?['profile_picture'],

        // Informasi seminar
        'seminar_id': seminarId,
        'seminar_title': seminar['title'] ?? '-',
        'seminar_poster': seminar['poster'],
        'seminar_start_datetime': seminar['start_datetime'],
        'seminar_price': seminar['price'],
      };

      // Buat signed URL untuk bukti pembayaran
      final proofPath = payment['payment_proof']?.toString();

      if (proofPath != null && proofPath.trim().isNotEmpty) {
        try {
          item['proof_url'] = await getProofSignedUrl(proofPath);
          item['proof_error'] = null;
        } catch (e) {
          debugPrint('Gagal membuat signed URL: $e');
          item['proof_url'] = null;
          item['proof_error'] = 'Bukti pembayaran tidak dapat ditampilkan.';
        }
      } else {
        item['proof_url'] = null;
        item['proof_error'] = 'Peserta belum mengunggah bukti pembayaran.';
      }

      result.add(item);
    }

    return result;
  }

  // =====================================================
  // 3. SIGNED URL BUKTI PEMBAYARAN
  // =====================================================

  Future<String> getProofSignedUrl(String path) async {
    if (path.trim().isEmpty) {
      throw Exception('Lokasi bukti pembayaran kosong.');
    }

    return await _client.storage
        .from(_bucketName)
        .createSignedUrl(path, 30 * 60);
  }

  // =====================================================
  // 4. SETUJUI PEMBAYARAN
  // =====================================================

  Future<void> approvePayment(int paymentId) async {
    await reviewPayment(paymentId: paymentId, decision: 'verified');
  }

  // =====================================================
  // 5. TOLAK PEMBAYARAN
  // =====================================================

  Future<void> rejectPayment({
    required int paymentId,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw Exception('Alasan penolakan wajib diisi.');
    }

    await reviewPayment(
      paymentId: paymentId,
      decision: 'rejected',
      rejectionReason: reason,
    );
  }

  // =====================================================
  // 6. PROSES VERIFIKASI MELALUI RPC SUPABASE
  // =====================================================

  Future<void> reviewPayment({
    required int paymentId,
    required String decision,
    String? rejectionReason,
  }) async {
    if (decision != 'verified' && decision != 'rejected') {
      throw Exception('Keputusan pembayaran tidak valid.');
    }

    if (decision == 'rejected' &&
        (rejectionReason == null || rejectionReason.trim().isEmpty)) {
      throw Exception('Alasan penolakan wajib diisi.');
    }

    await _client.rpc(
      'organizer_review_payment',
      params: {
        'p_payment_id': paymentId,
        'p_decision': decision,
        'p_rejection_reason': decision == 'rejected'
            ? rejectionReason!.trim()
            : null,
      },
    );
  }

  // =====================================================
  // 7. JUMLAH PEMBAYARAN PENDING
  // =====================================================

  Future<int> getPendingPaymentCount() async {
    final payments = await getPendingPayments();
    return payments.length;
  }

  // =====================================================
  // 8. FORMAT ERROR
  // =====================================================

  static String friendlyError(Object error) {
    if (error is PostgrestException) {
      if (error.code == '42501') {
        return 'Kamu tidak memiliki izin untuk memproses pembayaran ini.';
      }

      if (error.code == 'P0001') {
        return error.message;
      }

      if (error.message.toLowerCase().contains('row-level security')) {
        return 'Akses database ditolak. Periksa policy RLS.';
      }

      return 'Gagal memproses data: ${error.message}';
    }

    if (error is StorageException) {
      return 'Gagal mengakses bukti pembayaran: ${error.message}';
    }

    if (error is AuthException) {
      return 'Sesi login berakhir. Silakan login kembali.';
    }

    return error.toString().replaceFirst('Exception: ', '');
  }
}
