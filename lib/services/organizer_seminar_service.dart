
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

class OrganizerSeminarService {
  final SupabaseClient _client;

  OrganizerSeminarService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  // =====================================================
  // 1. GET OR CREATE ORGANIZER PROFILE
  // =====================================================

  Future<Map<String, dynamic>> getOrCreateOrganizerProfile() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Kamu harus login terlebih dahulu.');
    }

    final existing = await _client
        .from('organizer_profiles')
        .select(
          'organizer_id, user_id, organization_name, verification_status',
        )
        .eq('user_id', user.id)
        .maybeSingle();

    if (existing != null) {
      return Map<String, dynamic>.from(existing);
    }

    final userData = await _client
        .from('users')
        .select('full_name, username, email')
        .eq('user_id', user.id)
        .maybeSingle();

    if (userData == null) {
      throw Exception('Data akun tidak ditemukan di tabel users.');
    }

    final fullName = userData['full_name']?.toString().trim() ?? '';
    final username = userData['username']?.toString().trim() ?? '';
    final email = userData['email']?.toString().trim() ?? '';

    final organizationName = fullName.isNotEmpty
        ? fullName
        : username.isNotEmpty
            ? username
            : email.isNotEmpty
                ? email.split('@').first
                : 'Organizer ${user.id.substring(0, 8)}';

    try {
      final created = await _client
          .from('organizer_profiles')
          .insert({
            'user_id': user.id,
            'organization_name': organizationName,
            'verification_status': 'pending',
            'verified_at': null,
          })
          .select(
            'organizer_id, user_id, organization_name, verification_status',
          )
          .single();

      return Map<String, dynamic>.from(created);
    } catch (error) {
      final retry = await _client
          .from('organizer_profiles')
          .select(
            'organizer_id, user_id, organization_name, verification_status',
          )
          .eq('user_id', user.id)
          .maybeSingle();

      if (retry != null) {
        return Map<String, dynamic>.from(retry);
      }

      rethrow;
    }
  }

  // =====================================================
  // 2. ORGANIZER ID
  // =====================================================

  Future<int> getOrganizerId() async {
    final profile = await getOrCreateOrganizerProfile();
    final id = profile['organizer_id'];

    if (id is! num) {
      throw Exception('Organizer ID tidak valid.');
    }

    return id.toInt();
  }

  // =====================================================
  // 3. KATEGORI
  // =====================================================

  Future<List<Map<String, dynamic>>> getCategories() async {
    final response = await _client
        .from('categories')
        .select('category_id, category_name')
        .order('category_name');

    return List<Map<String, dynamic>>.from(response);
  }


  // =====================================================
  // 5. TAMBAHKAN SPEAKER BARU
  // =====================================================
    Future<int> createSpeaker({
      required String speakerName,
      String? speakerTitle,
      String? speakerBio,
    }) async {
      final response = await _client
          .from('speakers')
          .insert({
            'speaker_name': speakerName,
            'speaker_title': speakerTitle,
            'speaker_bio': speakerBio,
          })
          .select('speaker_id')
          .single();

      return (response['speaker_id'] as num).toInt();
    }
      // =====================================================
      // 6. UPLOAD POSTER SEMINAR
      // =====================================================

      Future<String> uploadPoster({
        required Uint8List bytes,
        required String fileName,
      }) async {
        final user = _client.auth.currentUser;

        if (user == null) {
          throw Exception('Sesi login tidak ditemukan.');
        }

        final extension = fileName.split('.').last.toLowerCase();

        const allowedExtensions = [
          'jpg',
          'jpeg',
          'png',
          'webp',
        ];

        if (!allowedExtensions.contains(extension)) {
          throw Exception('Format poster harus JPG, PNG, atau WEBP.');
        }

        String mimeType;

        switch (extension) {
          case 'png':
            mimeType = 'image/png';
            break;
          case 'webp':
            mimeType = 'image/webp';
            break;
          default:
            mimeType = 'image/jpeg';
        }

        if (bytes.length > 5 * 1024 * 1024) {
          throw Exception('Ukuran poster maksimal 5 MB.');
        }

        final path =
            '${user.id}/${DateTime.now().microsecondsSinceEpoch}.$extension';

        await _client.storage.from('seminar-posters').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: mimeType,
            upsert: false,
          ),
        );

        return _client.storage.from('seminar-posters').getPublicUrl(path);
      }

  // =====================================================
  // 7. BUAT SEMINAR
  // =====================================================

  Future<int> createSeminar({
    required String title,
    required int categoryId,
    required String eventType,
    required DateTime startDatetime,
    required DateTime endDatetime,
    required int quota,
    required num price,
    required String status,
    String? description,
    String? posterUrl,
    String? location,
    String? onlinePlatform,
    String? meetingLink,
    DateTime? registrationDeadline,
    List<String> speakerNames = const [],
  }) async {
    if (title.trim().isEmpty) {
      throw Exception('Judul seminar wajib diisi.');
    }

    if (categoryId <= 0) {
      throw Exception('Kategori tidak valid.');
    }

    if (!['online', 'offline', 'hybrid'].contains(eventType)) {
      throw Exception('Jenis seminar tidak valid.');
    }

    if (![
      'draft',
      'published',
      'ongoing',
      'completed',
      'cancelled',
    ].contains(status)) {
      throw Exception('Status seminar tidak valid.');
    }

    if (!endDatetime.isAfter(startDatetime)) {
      throw Exception('Waktu selesai harus setelah waktu mulai.');
    }

    if (quota <= 0) {
      throw Exception('Kuota harus lebih dari 0.');
    }

    if (price < 0) {
      throw Exception('Harga tidak boleh negatif.');
    }

    if (registrationDeadline != null &&
        !registrationDeadline.isBefore(startDatetime)) {
      throw Exception('Deadline harus sebelum seminar dimulai.');
    }

    final organizerId = await getOrganizerId();

    final seminarData = {
      'organizer_id': organizerId,
      'category_id': categoryId,
      'title': title.trim(),
      'description': _nullableText(description),
      'poster': _nullableText(posterUrl),
      'event_type': eventType,
      'location': _nullableText(location),
      'online_platform': _nullableText(onlinePlatform),
      'meeting_link': _nullableText(meetingLink),
      'start_datetime': startDatetime.toUtc().toIso8601String(),
      'end_datetime': endDatetime.toUtc().toIso8601String(),
      'registration_deadline':
          registrationDeadline?.toUtc().toIso8601String(),
      'quota': quota,
      'price': price,
      'status': status,
      'speaker_names': speakerNames
          .map((name) => name.trim())
          .where((name) => name.isNotEmpty)
          .toList(),
          };

    final response = await _client
        .from('seminars')
        .insert(seminarData)
        .select('seminar_id')
        .single();

    final id = response['seminar_id'];

    if (id is! num) {
      throw Exception('ID seminar tidak berhasil diperoleh.');
    }

    return id.toInt();
  }


  // =====================================================
  // 8. UPDATE SEMINAR MILIK ORGANIZER
  // =====================================================

  Future<void> updateSeminar({
    required int seminarId,
    required String title,
    required int categoryId,
    required String eventType,
    required DateTime startDatetime,
    required DateTime endDatetime,
    required int quota,
    required num price,
    required String status,
    String? description,
    String? posterUrl,
    String? location,
    String? onlinePlatform,
    String? meetingLink,
    DateTime? registrationDeadline,
    List<String> speakerNames = const [],
  }) async {
    if (seminarId <= 0) {
      throw Exception('ID seminar tidak valid.');
    }

    if (title.trim().isEmpty) {
      throw Exception('Judul seminar wajib diisi.');
    }

    if (categoryId <= 0) {
      throw Exception('Kategori tidak valid.');
    }

    if (!['online', 'offline', 'hybrid'].contains(eventType)) {
      throw Exception('Jenis seminar tidak valid.');
    }

    if (!['draft', 'published', 'ongoing', 'completed', 'cancelled']
        .contains(status)) {
      throw Exception('Status seminar tidak valid.');
    }

    if (!endDatetime.isAfter(startDatetime)) {
      throw Exception('Waktu selesai harus setelah waktu mulai.');
    }

    if (quota <= 0) {
      throw Exception('Kuota harus lebih dari 0.');
    }

    if (price < 0) {
      throw Exception('Harga tidak boleh negatif.');
    }

    if (registrationDeadline != null &&
        !registrationDeadline.isBefore(startDatetime)) {
      throw Exception('Deadline harus sebelum seminar dimulai.');
    }

    final organizerId = await getOrganizerId();

    final updated = await _client
        .from('seminars')
        .update({
          'category_id': categoryId,
          'title': title.trim(),
          'description': _nullableText(description),
          'poster': _nullableText(posterUrl),
          'event_type': eventType,
          'location': _nullableText(location),
          'online_platform': _nullableText(onlinePlatform),
          'meeting_link': _nullableText(meetingLink),
          'start_datetime': startDatetime.toUtc().toIso8601String(),
          'end_datetime': endDatetime.toUtc().toIso8601String(),
          'registration_deadline':
              registrationDeadline?.toUtc().toIso8601String(),
          'quota': quota,
          'price': price,
          'status': status,
          'speaker_names': speakerNames
              .map((name) => name.trim())
              .where((name) => name.isNotEmpty)
              .toList(),
        })
        .eq('seminar_id', seminarId)
        .eq('organizer_id', organizerId)
        .select('seminar_id');

    if (updated.isEmpty) {
      throw Exception(
        'Seminar tidak ditemukan atau bukan milik akunmu.',
      );
    }
  }

  // =====================================================
  // 9. HAPUS SEMINAR MILIK ORGANIZER
  // true  = seminar dihapus permanen
  // false = seminar dibatalkan karena memiliki riwayat
  // =====================================================

  Future<bool> deleteSeminar(int seminarId) async {
    if (seminarId <= 0) {
      throw Exception('ID seminar tidak valid.');
    }

    final organizerId = await getOrganizerId();

    final ownedSeminar = await _client
        .from('seminars')
        .select('seminar_id')
        .eq('seminar_id', seminarId)
        .eq('organizer_id', organizerId)
        .maybeSingle();

    if (ownedSeminar == null) {
      throw Exception(
        'Seminar tidak ditemukan atau bukan milik akunmu.',
      );
    }

    // Pastikan riwayat peserta tetap aman.
    final registrations = await _client
        .from('registrations')
        .select('registration_id')
        .eq('seminar_id', seminarId)
        .limit(1);

    // Pastikan materi yang sudah diunggah tidak terhapus.
    final materials = await _client
        .from('materials')
        .select('seminar_id')
        .eq('seminar_id', seminarId)
        .limit(1);

    if (registrations.isNotEmpty || materials.isNotEmpty) {
      await _client
          .from('seminars')
          .update({'status': 'cancelled'})
          .eq('seminar_id', seminarId)
          .eq('organizer_id', organizerId);

      return false;
    }

    // Hapus relasi speaker (jika ada) sebelum menghapus seminar.
    await _client
        .from('seminar_speakers')
        .delete()
        .eq('seminar_id', seminarId);

    final deleted = await _client
        .from('seminars')
        .delete()
        .eq('seminar_id', seminarId)
        .eq('organizer_id', organizerId)
        .select('seminar_id');

    if (deleted.isEmpty) {
      throw Exception('Seminar gagal dihapus.');
    }

    return true;
  }

  // =====================================================
  // 10. HUBUNGKAN SPEAKER KE SEMINAR
  // =====================================================

  Future<void> attachSpeakerToSeminar({
    required int seminarId,
    required int speakerId,
  }) async {
    if (seminarId <= 0 || speakerId <= 0) {
      throw Exception('ID seminar atau speaker tidak valid.');
    }

    // Cek relasi agar tidak terjadi duplikasi.
    final existingLink = await _client
        .from('seminar_speakers')
        .select('seminar_speaker_id')
        .eq('seminar_id', seminarId)
        .eq('speaker_id', speakerId)
        .limit(1)
        .maybeSingle();

    if (existingLink != null) return;

    // Simpan hubungan menggunakan foreign key.
    await _client.from('seminar_speakers').insert({
      'seminar_id': seminarId,
      'speaker_id': speakerId,
    });
  }

  // =====================================================
  // 11. SEMINAR MILIK ORGANIZER
  // =====================================================

  Future<List<Map<String, dynamic>>> getMySeminars() async {
    final organizerId = await getOrganizerId();

    final response = await _client
        .from('seminars')
        .select('''
          seminar_id,
          organizer_id,
          category_id,
          title,
          description,
          poster,
          speaker_names,
          event_type,
          location,
          online_platform,
          meeting_link,
          start_datetime,
          end_datetime,
          registration_deadline,
          quota,
          price,
          status,
          created_at,
          updated_at,
          categories(category_name)
        ''')
        .eq('organizer_id', organizerId)
        .order('start_datetime', ascending: true);

    return List<Map<String, dynamic>>.from(response);
  }

  // =====================================================
  // 12. FILTER STATUS
  // =====================================================

  Future<List<Map<String, dynamic>>> getSeminarsByStatus(
    String status,
  ) async {
    final seminars = await getMySeminars();

    return seminars.where((seminar) {
      return seminar['status'] == status;
    }).toList();
  }

  // =====================================================
  // 13. TOTAL SEMINAR
  // =====================================================

  Future<int> getTotalSeminars() async {
    final seminars = await getMySeminars();
    return seminars.length;
  }

  // =====================================================
  // 14. HELPER
  // =====================================================

  String? _nullableText(String? value) {
    final result = value?.trim();

    if (result == null || result.isEmpty) {
      return null;
    }

    return result;
  }
}
