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
  // 8. DAFTAR SERTIFIKAT YANG SUDAH DITERBITKAN
  // =====================================================

  Future<List<Map<String, dynamic>>> getIssuedCertificates(int seminarId) async {
    await _ensureOwnSeminar(seminarId);

    final registrations = List<Map<String, dynamic>>.from(
      await _client.from('registrations')
          .select('registration_id, user_id')
          .eq('seminar_id', seminarId),
    );
    final registrationIds = registrations
        .map((row) => _toInt(row['registration_id']))
        .whereType<int>()
        .toList();
    if (registrationIds.isEmpty) return [];

    final certificates = List<Map<String, dynamic>>.from(
      await _client.from('certificates')
          .select('certificate_id, registration_id, certificate_number, certificate_url, issued_at')
          .inFilter('registration_id', registrationIds)
          .order('issued_at', ascending: false),
    ).where((row) => (row['certificate_url']?.toString().trim() ?? '').isNotEmpty).toList();
    if (certificates.isEmpty) return [];

    final registrationsById = {
      for (final row in registrations) _toInt(row['registration_id']): row,
    };
    final userIds = certificates
        .map((row) => registrationsById[_toInt(row['registration_id'])]?['user_id']?.toString())
        .whereType<String>()
        .toSet()
        .toList();
    final users = userIds.isEmpty ? <Map<String, dynamic>>[] :
        List<Map<String, dynamic>>.from(
          await _client.from('users').select('user_id, full_name, email')
              .inFilter('user_id', userIds),
        );
    final usersById = {for (final row in users) row['user_id'].toString(): row};

    return certificates.map((certificate) {
      final registration = registrationsById[_toInt(certificate['registration_id'])];
      final user = usersById[registration?['user_id']?.toString()];
      return <String, dynamic>{
        ...certificate,
        'participant_name': user?['full_name'] ?? 'Nama tidak tersedia',
        'participant_email': user?['email'] ?? '-',
      };
    }).toList();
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
