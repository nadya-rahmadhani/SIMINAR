
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/seminar.dart';

abstract final class DbStatus {

  static const registered = 'registered';
  static const cancelled = 'cancelled';

  static const paymentFree = 'unpaid';
  static const paymentPending = 'pending';
  static const paymentVerified = 'paid';
  static const paymentRejected = 'failed';

  static const attendanceNotYet = 'not_checked';

  static const reportPending = 'pending';
}

const String paymentProofBucket = 'payment-proofs';

const String paymentMethodBca = 'transfer_bca';

const int maxProofBytes = 5 * 1024 * 1024;

class ProofFile {
  final String name;
  final Uint8List bytes;

  const ProofFile({required this.name, required this.bytes});

  int get size => bytes.length;

  String get extension {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  }

  String? get contentType => switch (extension) {
        'pdf' => 'application/pdf',
        'png' => 'image/png',
        'jpg' || 'jpeg' => 'image/jpeg',
        _ => null,
      };
}

class MyRegistration {
  final int id;
  final String registrationStatus;
  final String paymentStatus;

  final bool hasPendingProof;

  const MyRegistration({
    required this.id,
    required this.registrationStatus,
    required this.paymentStatus,
    required this.hasPendingProof,
  });

  bool get isConfirmed =>
    registrationStatus == DbStatus.registered &&
    (paymentStatus == DbStatus.paymentFree ||
        paymentStatus == DbStatus.paymentVerified);

  bool get isRejected => paymentStatus == DbStatus.paymentRejected;

  bool get isWaitingVerification =>
      paymentStatus == DbStatus.paymentPending && hasPendingProof;

  bool get needsProof => !isConfirmed && !isWaitingVerification;
}

class ParticipantInfo {
  final String name;
  final String email;
  final String phone;

  const ParticipantInfo({
    required this.name,
    required this.email,
    required this.phone,
  });
}

class RegistrationException implements Exception {
  final String message;
  const RegistrationException(this.message);

  @override
  String toString() => message;
}

class RegistrationService {
  SupabaseClient get _client => Supabase.instance.client;

  String _requireUserId() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const RegistrationException(
        'Sesi login berakhir. Silakan masuk kembali.',
      );
    }
    return user.id;
  }

  int _requireSeminarId(Seminar seminar) {
    final id = seminar.dbId;
    if (id == null) {
      throw const RegistrationException('Seminar ini tidak valid.');
    }
    return id;
  }

  void _ensureOpen(Seminar seminar) {
    if (seminar.registrationClosed) {
      throw const RegistrationException('Pendaftaran seminar ini sudah ditutup.');
    }
    if (seminar.isFull) {
      throw const RegistrationException('Kuota peserta sudah penuh.');
    }
  }

  Future<ParticipantInfo> fetchParticipant() async {
    final user = _client.auth.currentUser;
    final meta = user?.userMetadata ?? const <String, dynamic>{};
    var name = meta['full_name']?.toString() ?? '';
    var email = user?.email ?? '';
    var phone = meta['phone_number']?.toString() ?? '';

    if (user != null) {
      try {
        final row = await _client
            .from('users')
            .select('full_name, email, phone_number')
            .eq('user_id', user.id)
            .maybeSingle();
        if (row != null) {
          name = row['full_name']?.toString() ?? name;
          email = row['email']?.toString() ?? email;
          phone = row['phone_number']?.toString() ?? phone;
        }
      } catch (e) {
        debugPrint('Gagal membaca tabel users, pakai metadata Auth: $e');
      }
    }

    String orDash(String v) => v.trim().isEmpty ? '-' : v.trim();
    return ParticipantInfo(
      name: orDash(name),
      email: orDash(email),
      phone: orDash(phone),
    );
  }

  Future<MyRegistration?> findMine(int seminarId) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;

    final row = await _client
        .from('registrations')
        .select('registration_id, registration_status, payment_status')
        .eq('user_id', uid)
        .eq('seminar_id', seminarId)
        .neq('registration_status', DbStatus.cancelled)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (row == null) return null;

    final id = (row['registration_id'] as num).toInt();
    final paymentStatus = row['payment_status']?.toString() ?? '';

    var hasPendingProof = false;
    if (paymentStatus == DbStatus.paymentPending) {
      try {
        final pending = await _client
            .from('payments')
            .select('payment_id')
            .eq('registration_id', id)
            .eq('verification_status', DbStatus.paymentPending)
            .limit(1);
        hasPendingProof = pending.isNotEmpty;
      } catch (e) {

        debugPrint('Gagal memeriksa tabel payments: $e');
        hasPendingProof = true;
      }
    }

    return MyRegistration(
      id: id,
      registrationStatus: row['registration_status']?.toString() ?? '',
      paymentStatus: paymentStatus,
      hasPendingProof: hasPendingProof,
    );
  }

  Future<int> registerFree(Seminar seminar) async {
    final uid = _requireUserId();
    final seminarId = _requireSeminarId(seminar);
    if (!seminar.isFree) {
      throw const RegistrationException(
        'Seminar ini berbayar. Lanjutkan ke pembayaran.',
      );
    }
    _ensureOpen(seminar);

    if (await findMine(seminarId) != null) {
      throw const RegistrationException('Kamu sudah terdaftar di seminar ini.');
    }
    return _insertRegistration(uid, seminarId, DbStatus.paymentVerified);
  }

  Future<int> submitPaid(
    Seminar seminar,
    ProofFile proof, {
    MyRegistration? existing,
  }) async {
    final uid = _requireUserId();
    final seminarId = _requireSeminarId(seminar);

    final contentType = proof.contentType;
    if (contentType == null) {
      throw const RegistrationException('Format file harus PDF, JPG, atau PNG.');
    }
    if (proof.size > maxProofBytes) {
      throw const RegistrationException('Ukuran file maksimal 5 MB.');
    }

    final current = existing ?? await findMine(seminarId);
    if (current != null && !current.needsProof) {
      throw RegistrationException(
        current.isConfirmed
            ? 'Kamu sudah terdaftar di seminar ini.'
            : 'Bukti pembayaranmu sedang diverifikasi penyelenggara.',
      );
    }
    if (current == null) _ensureOpen(seminar);

    final path = '$uid/$seminarId/'
        '${DateTime.now().millisecondsSinceEpoch}.${proof.extension}';
    await _client.storage.from(paymentProofBucket).uploadBinary(
          path,
          proof.bytes,
          fileOptions: FileOptions(contentType: contentType),
        );

    try {

      final registrationId = current?.id ??
          await _insertRegistration(uid, seminarId, DbStatus.paymentPending);

      await _client.from('payments').insert({
        'registration_id': registrationId,
        'payment_method': paymentMethodBca,
        'amount': seminar.price,
        'payment_proof': path,
        'payment_date': _now(),
        'verification_status': DbStatus.paymentPending,
        'created_at': _now(),
      });
      return registrationId;
    } catch (_) {
      await _removeProof(path);
      rethrow;
    }
  }

  Future<void> report(
    Seminar seminar, {
    required String reason,
    String description = '',
  }) async {
    final uid = _requireUserId();
    final seminarId = _requireSeminarId(seminar);
    await _client.from('reports').insert({
      'user_id': uid,
      'seminar_id': seminarId,
      'report_reason': reason,
      'report_description': description.trim().isEmpty ? null : description.trim(),
      'report_status': DbStatus.reportPending,
      'reported_at': _now(),
    });
  }

  Future<int> _insertRegistration(
    String uid,
    int seminarId,
    String paymentStatus,
  ) async {
    final now = _now();
    final row = await _client
        .from('registrations')
        .insert({
          'user_id': uid,
          'seminar_id': seminarId,
          'registration_date': now,
          'registration_status': DbStatus.registered,
          'payment_status': paymentStatus,
          'attendance_status': DbStatus.attendanceNotYet,
          'created_at': now,
          'updated_at': now,
        })
        .select('registration_id')
        .single();
    return (row['registration_id'] as num).toInt();
  }

  Future<void> _removeProof(String path) async {
    try {
      await _client.storage.from(paymentProofBucket).remove([path]);
    } catch (e) {
      debugPrint('Gagal menghapus bukti yang tidak terpakai ($path): $e');
    }
  }

  static String _now() => DateTime.now().toUtc().toIso8601String();

  static String friendlyError(Object error) {
    if (error is RegistrationException) return error.message;
    if (error is PostgrestException) {
      switch (error.code) {
        case '23505':
          return 'Kamu sudah terdaftar di seminar ini.';
        case 'P0001':

          return error.message;
        case '42501':
          return 'Akses ditolak database (RLS). Pastikan SQL '
              'jelajah_seminar.sql sudah dijalankan.';
        case '23514':
          return 'Data ditolak database karena nilai status tidak sesuai '
              'aturan tabel.';
      }
      if (error.message.toLowerCase().contains('row-level security')) {
        return 'Akses ditolak database (RLS). Pastikan SQL '
            'jelajah_seminar.sql sudah dijalankan.';
      }
      return 'Gagal menyimpan data: ${error.message}';
    }
    if (error is StorageException) {
      final message = error.message.toLowerCase();
      if (message.contains('bucket not found')) {
        return 'Penyimpanan bukti pembayaran belum disiapkan '
            '(bucket $paymentProofBucket).';
      }
      if ('${error.statusCode}' == '403' || message.contains('security')) {
        return 'Tidak diizinkan mengunggah bukti. Periksa policy Storage.';
      }
      return 'Gagal mengunggah bukti pembayaran: ${error.message}';
    }
    if (error is AuthException) {
      return 'Sesi login berakhir. Silakan masuk kembali.';
    }
    return 'Terjadi kendala koneksi. Periksa internet lalu coba lagi.';
  }
}
