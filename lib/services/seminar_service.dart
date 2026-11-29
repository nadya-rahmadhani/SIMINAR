import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/seminar.dart';

/// Membaca data seminar dari tabel `seminars` di Supabase.
/// Query mengikuti `HomeService` (status 'aktif', relasi kategori dan penyelenggara).
class SeminarService {
  final SupabaseClient _client = Supabase.instance.client;

  static const String _columns =
      '*, categories(category_name), organizer_profiles(organization_name)';

  /// Semua seminar aktif, diurutkan dari tanggal terdekat.
  Future<List<Seminar>> fetchActive() async {
    final res = await _client
        .from('seminars')
        .select(_columns)
        .eq('status', 'aktif')
        .order('start_datetime', ascending: true);

    return (res as List)
        .map((row) => Seminar.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  /// Satu seminar berdasarkan id, atau null jika tidak ditemukan.
  Future<Seminar?> fetchById(String id) async {
    final row = await _client
        .from('seminars')
        .select(_columns)
        .eq('seminar_id', id)
        .maybeSingle();
    return row == null ? null : Seminar.fromJson(row);
  }
}
