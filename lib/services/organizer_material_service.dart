import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'organizer_peserta_service.dart';
import 'organizer_seminar_service.dart';

class OrganizerMaterialService {
  final SupabaseClient _client;

  late final OrganizerSeminarService _seminarService;
  late final OrganizerPesertaService _pesertaService;

  static const String materialBucket = 'materials';
  static const String certificateBucket = 'certificates';

  static const int maxFileSize = 20 * 1024 * 1024;

  OrganizerMaterialService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client {
    _seminarService = OrganizerSeminarService(client: _client);
    _pesertaService = OrganizerPesertaService(client: _client);
  }

  // =====================================================
  // 1. AUTH HELPER
  // =====================================================

  String _requireUserId() {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Sesi login berakhir. Silakan masuk kembali.');
    }

    return user.id;
  }

  static int? _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  // =====================================================
  // 2. AMBIL SEMINAR MILIK ORGANIZER
  // =====================================================

  Future<List<Map<String, dynamic>>> getMySeminars() async {
    return _seminarService.getMySeminars();
  }

  Future<List<Map<String, dynamic>>>
  getMySeminarsWithParticipantCounts() async {
    return _pesertaService.getMySeminarsWithParticipantCounts();
  }

  Future<void> _ensureOwnSeminar(int seminarId) async {
    final seminars = await getMySeminars();

    final isOwner = seminars.any(
      (seminar) => _toInt(seminar['seminar_id']) == seminarId,
    );

    if (!isOwner) {
      throw Exception('Seminar tidak ditemukan atau bukan milikmu.');
    }
  }

  // =====================================================
  // 3. AMBIL MATERI SEMINAR
  // =====================================================

  Future<List<Map<String, dynamic>>> getMaterials(int seminarId) async {
    final response = await _client
        .from('materials')
        .select('''
          material_id,
          seminar_id,
          material_title,
          material_description,
          file_url,
          uploaded_at
        ''')
        .eq('seminar_id', seminarId)
        .order('uploaded_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  // =====================================================
  // 4. UPLOAD MATERI
  // =====================================================

  Future<void> uploadMaterial({
    required int seminarId,
    required String title,
    required String fileName,
    required Uint8List bytes,
    String description = '',
  }) async {
    final uid = _requireUserId();

    if (title.trim().isEmpty) {
      throw Exception('Judul materi wajib diisi.');
    }

    if (bytes.isEmpty) {
      throw Exception('File materi kosong.');
    }

    if (bytes.length > maxFileSize) {
      throw Exception('Ukuran file maksimal 20 MB.');
    }

    await _ensureOwnSeminar(seminarId);

    final contentType = _materialContentType(fileName);
    final safeName = _safeFileName(fileName);

    final path =
        '$uid/$seminarId/'
        '${DateTime.now().millisecondsSinceEpoch}_$safeName';

    // Simpan metadata terlebih dahulu agar file bisa
    // dihapus melalui Storage policy jika upload gagal.
    final inserted = await _client
        .from('materials')
        .insert({
          'seminar_id': seminarId,
          'material_title': title.trim(),
          'material_description': description.trim().isEmpty
              ? null
              : description.trim(),
          'file_url': path,
        })
        .select('material_id')
        .single();

    final materialId = _toInt(inserted['material_id']);

    try {
      await _client.storage
          .from(materialBucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: contentType),
          );
    } catch (_) {
      // Bersihkan file jika upload sempat membuat objek.
      try {
        await _client.storage.from(materialBucket).remove([path]);
      } catch (_) {}

      // Hapus metadata yang belum memiliki file.
      if (materialId != null) {
        try {
          await _client
              .from('materials')
              .delete()
              .eq('material_id', materialId);
        } catch (_) {}
      }

      rethrow;
    }
  }

  String _materialContentType(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();

    switch (extension) {
      case 'pdf':
        return 'application/pdf';

      case 'ppt':
        return 'application/vnd.ms-powerpoint';

      case 'pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';

      default:
        throw Exception('Format file harus PDF, PPT, atau PPTX.');
    }
  }

  // =====================================================
  // 5. EDIT INFORMASI MATERI
  // =====================================================

  Future<void> updateMaterial({
    required int materialId,
    required String title,
    String description = '',
  }) async {
    if (title.trim().isEmpty) {
      throw Exception('Judul materi wajib diisi.');
    }

    await _client
        .from('materials')
        .update({
          'material_title': title.trim(),
          'material_description': description.trim().isEmpty
              ? null
              : description.trim(),
        })
        .eq('material_id', materialId);
  }

  // =====================================================
  // 6. HAPUS MATERI
  // =====================================================

  Future<void> deleteMaterial(Map<String, dynamic> material) async {
    final materialId = _toInt(material['material_id']);

    if (materialId == null) {
      throw Exception('ID materi tidak valid.');
    }

    final fileUrl = material['file_url']?.toString() ?? '';

    if (fileUrl.isNotEmpty) {
      final path = _storageObjectPath(fileUrl, materialBucket);

      // Hapus file sebelum record agar Storage policy
      // masih dapat memeriksa kepemilikan materi.
      await _client.storage.from(materialBucket).remove([path]);
    }

    await _client.from('materials').delete().eq('material_id', materialId);
  }

  // =====================================================
  // 7. SIGNED URL MATERI
  // MENDUKUNG URL LAMA DAN PATH BARU
  // =====================================================

  Future<String> getMaterialSignedUrl(
    Map<String, dynamic> material, {
    int expiresIn = 3600,
  }) async {
    final fileUrl = material['file_url']?.toString() ?? '';

    if (fileUrl.isEmpty) {
      throw Exception('File materi belum tersedia.');
    }

    final path = _storageObjectPath(fileUrl, materialBucket);

    return _client.storage
        .from(materialBucket)
        .createSignedUrl(path, expiresIn);
  }

  // =====================================================
  // 8. AMBIL PESERTA + STATUS SERTIFIKAT
  // =====================================================

  Future<List<Map<String, dynamic>>> getParticipantsWithCertificates(
    int seminarId,
  ) async {
    final participants = await _pesertaService.getParticipants(seminarId);

    if (participants.isEmpty) return [];

    final eligibleParticipants = participants.where(_isCertificateEligible);

    final registrationIds = eligibleParticipants
        .map((participant) => _toInt(participant['registration_id']))
        .whereType<int>()
        .toList();

    final certificatesByRegistration = <int, Map<String, dynamic>>{};

    if (registrationIds.isNotEmpty) {
      final response = await _client
          .from('certificates')
          .select('''
            certificate_id,
            registration_id,
            certificate_number,
            certificate_url,
            issued_at
          ''')
          .inFilter('registration_id', registrationIds);

      for (final certificate in List<Map<String, dynamic>>.from(response)) {
        final id = _toInt(certificate['registration_id']);

        if (id != null) {
          certificatesByRegistration[id] = certificate;
        }
      }
    }

    return participants.map((participant) {
      final registrationId = _toInt(participant['registration_id']);

      return {
        ...participant,
        'certificate': registrationId == null
            ? null
            : certificatesByRegistration[registrationId],
        'certificate_eligible': _isCertificateEligible(participant),
      };
    }).toList();
  }

  // =====================================================
  // 9. VALIDASI PESERTA SERTIFIKAT
  // =====================================================

  bool _isCertificateEligible(Map<String, dynamic> participant) {
    final registrationStatus = participant['registration_status']
        ?.toString()
        .toLowerCase();

    final paymentStatus = participant['payment_status']
        ?.toString()
        .toLowerCase();

    // Seminar gratis otomatis paid.
    return registrationStatus == 'registered' && paymentStatus == 'paid';
  }

  Future<void> _ensureEligibleRegistration({
    required int seminarId,
    required int registrationId,
  }) async {
    final participants = await _pesertaService.getParticipants(seminarId);

    Map<String, dynamic>? selectedParticipant;

    for (final participant in participants) {
      if (_toInt(participant['registration_id']) == registrationId) {
        selectedParticipant = participant;
        break;
      }
    }

    if (selectedParticipant == null ||
        !_isCertificateEligible(selectedParticipant)) {
      throw Exception('Peserta belum memenuhi syarat menerima sertifikat.');
    }
  }

  // =====================================================
  // 10. UPLOAD SERTIFIKAT PESERTA
  // =====================================================

  Future<void> uploadCertificate({
    required int seminarId,
    required int registrationId,
    required String fileName,
    required Uint8List bytes,
    Map<String, dynamic>? existingCertificate,
  }) async {
    final uid = _requireUserId();

    if (!fileName.toLowerCase().endsWith('.pdf')) {
      throw Exception('Sertifikat harus menggunakan PDF.');
    }

    if (bytes.isEmpty) {
      throw Exception('File sertifikat kosong.');
    }

    if (bytes.length > maxFileSize) {
      throw Exception('Ukuran sertifikat maksimal 20 MB.');
    }

    await _ensureOwnSeminar(seminarId);

    await _ensureEligibleRegistration(
      seminarId: seminarId,
      registrationId: registrationId,
    );

    final safeName = _safeFileName(fileName);

    final prefix = '$uid/$seminarId/$registrationId/';

    final oldPath = existingCertificate == null
        ? null
        : _storageObjectPath(
            existingCertificate['certificate_url'].toString(),
            certificateBucket,
          );

    final canReusePath = oldPath != null && oldPath.startsWith(prefix);

    final path = canReusePath
        ? oldPath
        : '$prefix${DateTime.now().millisecondsSinceEpoch}_$safeName';

    final certificateId = existingCertificate == null
        ? null
        : _toInt(existingCertificate['certificate_id']);

    // Sertifikat baru: buat record terlebih dahulu.
    if (existingCertificate == null) {
      final certificateNumber =
          'SIM-$seminarId-$registrationId-'
          '${DateTime.now().millisecondsSinceEpoch}';

      final inserted = await _client
          .from('certificates')
          .insert({
            'registration_id': registrationId,
            'certificate_number': certificateNumber,
            'certificate_url': path,
          })
          .select('certificate_id')
          .single();

      final newId = _toInt(inserted['certificate_id']);

      try {
        await _client.storage
            .from(certificateBucket)
            .uploadBinary(
              path,
              bytes,
              fileOptions: const FileOptions(contentType: 'application/pdf'),
            );
      } catch (_) {
        try {
          await _client.storage.from(certificateBucket).remove([path]);
        } catch (_) {}

        if (newId != null) {
          try {
            await _client
                .from('certificates')
                .delete()
                .eq('certificate_id', newId);
          } catch (_) {}
        }

        rethrow;
      }

      return;
    }

    if (certificateId == null) {
      throw Exception('ID sertifikat tidak valid.');
    }

    // Sertifikat lama: gunakan path yang sama jika
    // memungkinkan agar tidak meninggalkan file duplikat.
    if (canReusePath) {
      await _client.storage
          .from(certificateBucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'application/pdf',
              upsert: true,
            ),
          );

      return;
    }

    // Jika path lama bukan milik struktur baru,
    // pindahkan referensi record ke path baru.
    await _client
        .from('certificates')
        .update({'certificate_url': path})
        .eq('certificate_id', certificateId);

    try {
      await _client.storage
          .from(certificateBucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(contentType: 'application/pdf'),
          );
    } catch (_) {
      // Kembalikan referensi lama jika upload gagal.
      await _client
          .from('certificates')
          .update({'certificate_url': oldPath})
          .eq('certificate_id', certificateId);

      rethrow;
    }
  }

  // =====================================================
  // 11. HAPUS SERTIFIKAT
  // =====================================================

  Future<void> deleteCertificate(Map<String, dynamic> certificate) async {
    final certificateId = _toInt(certificate['certificate_id']);

    if (certificateId == null) {
      throw Exception('ID sertifikat tidak valid.');
    }

    final fileUrl = certificate['certificate_url']?.toString() ?? '';

    if (fileUrl.isNotEmpty) {
      final path = _storageObjectPath(fileUrl, certificateBucket);

      // Hapus file saat record sertifikat masih tersedia.
      await _client.storage.from(certificateBucket).remove([path]);
    }

    await _client
        .from('certificates')
        .delete()
        .eq('certificate_id', certificateId);
  }

  // =====================================================
  // 12. SIGNED URL SERTIFIKAT
  // =====================================================

  Future<String> getCertificateSignedUrl(
    Map<String, dynamic> certificate, {
    int expiresIn = 3600,
  }) async {
    final fileUrl = certificate['certificate_url']?.toString() ?? '';

    if (fileUrl.isEmpty) {
      throw Exception('File sertifikat belum tersedia.');
    }

    final path = _storageObjectPath(fileUrl, certificateBucket);

    return _client.storage
        .from(certificateBucket)
        .createSignedUrl(path, expiresIn);
  }

  // =====================================================
  // 13. STORAGE PATH HELPER
  // MENDUKUNG URL LAMA DAN PATH BARU
  // =====================================================

  String _storageObjectPath(String value, String bucket) {
    final trimmed = value.trim();

    if (trimmed.isEmpty) {
      throw Exception('Lokasi file tidak tersedia.');
    }

    final uri = Uri.tryParse(trimmed);

    if (uri != null && uri.hasScheme) {
      final segments = uri.pathSegments;
      final index = segments.lastIndexOf(bucket);

      if (index >= 0 && index + 1 < segments.length) {
        return segments.skip(index + 1).join('/');
      }

      throw Exception('URL file tidak sesuai dengan bucket $bucket.');
    }

    return trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
  }

  // =====================================================
  // 14. NAMA FILE HELPER
  // =====================================================

  String _safeFileName(String fileName) {
    final baseName = fileName.replaceAll('\\', '/').split('/').last;

    final safeName = baseName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

    return safeName.isEmpty ? 'file' : safeName;
  }
}
