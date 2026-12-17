import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/seminar.dart';

class SeminarService {
  final SupabaseClient _client = Supabase.instance.client;

  static const String _columns =
      '*, categories(category_name), organizer_profiles(organization_name, user_id, users(full_name))';


  Future<List<Seminar>> fetchActive() async {
    final res = await _client
        .from('seminars')
        .select(_columns)
        .isFilter('deleted_at', null)
        .eq('status', 'published')
        .gte('end_datetime', DateTime.now().toUtc().toIso8601String())
        .order('start_datetime', ascending: true);

    final seminars = res.map(Seminar.fromJson).toList();
    return _withExtras(seminars);
  }


  Future<Seminar?> fetchById(String id) async {
    final dbId = int.tryParse(id);
    if (dbId == null) return null;
    final row = await _client
        .from('seminars')
        .select(_columns)
        .eq('seminar_id', dbId)
        .maybeSingle();
    if (row == null) return null;

    final seminar = (await _withExtras([Seminar.fromJson(row)])).first;
    return seminar.copyWith(agenda: await _fetchAgenda(dbId));
  }

  Future<List<Seminar>> _withExtras(List<Seminar> seminars) async {
    final ids = [
      for (final s in seminars)
        if (s.dbId != null) s.dbId!,
    ];
    if (ids.isEmpty) return seminars;

    final stats = await _fetchStats(ids);
    // New seminars store names directly in seminars.speaker_names.
    // Query the older relationship only for seminars without those names.
    final legacyIds = [
      for (final s in seminars)
        if (s.dbId != null && s.speakers.isEmpty) s.dbId!,
    ];
    final speakers = legacyIds.isEmpty
        ? <int, List<String>>{}
        : await _fetchSpeakers(legacyIds);

    return [
      for (final s in seminars)
        s.copyWith(
          registered: stats[s.dbId]?.registered,
          rating: stats[s.dbId]?.rating,
          reviewCount: stats[s.dbId]?.reviewCount,
          speakers: s.speakers.isNotEmpty ? s.speakers : speakers[s.dbId],
        ),
    ];
  }

  Future<Map<int, _SeminarStats>> _fetchStats(List<int> ids) async {
    try {
      final res = await _client
          .rpc('get_seminar_stats', params: {'p_seminar_ids': ids});
      final result = <int, _SeminarStats>{};
      for (final row in (res as List).cast<Map<String, dynamic>>()) {
        final id = (row['seminar_id'] as num).toInt();
        result[id] = _SeminarStats(
          registered: (row['registered_count'] as num?)?.toInt() ?? 0,
          rating: (row['avg_rating'] as num?)?.toDouble() ?? 0,
          reviewCount: (row['review_count'] as num?)?.toInt() ?? 0,
        );
      }
      return result;
    } catch (e) {

      debugPrint('get_seminar_stats gagal (sudah jalankan SQL?): $e');
      return const {};
    }
  }

  Future<Map<int, List<String>>> _fetchSpeakers(List<int> ids) async {
    try {
      final res = await _client
          .from('seminar_speakers')
          .select('seminar_id, speakers(speaker_name, speaker_title)')
          .inFilter('seminar_id', ids);
      final result = <int, List<String>>{};
      for (final row in res) {
        final speaker = row['speakers'] as Map<String, dynamic>?;
        final name = speaker?['speaker_name']?.toString().trim() ?? '';
        if (name.isEmpty) continue;
        final title = speaker?['speaker_title']?.toString().trim() ?? '';
        final id = (row['seminar_id'] as num).toInt();
        result
            .putIfAbsent(id, () => [])
            .add(title.isEmpty ? name : '$name — $title');
      }
      return result;
    } catch (e) {
      debugPrint('Gagal memuat pembicara: $e');
      return const {};
    }
  }

  Future<List<AgendaItem>> _fetchAgenda(int seminarId) async {
    try {
      final res = await _client
          .from('agenda')
          .select('agenda_title, description, start_time, end_time')
          .eq('seminar_id', seminarId)
          .order('start_time', ascending: true);
      return [
        for (final row in res)
          AgendaItem(
            _agendaTime(row['start_time'], row['end_time']),
            row['agenda_title']?.toString() ?? '',
            description: row['description']?.toString() ?? '',
          ),
      ];
    } catch (e) {
      debugPrint('Gagal memuat agenda: $e');
      return const [];
    }
  }

  String _agendaTime(dynamic start, dynamic end) {
    final s = DateTime.tryParse(start?.toString() ?? '')?.toLocal();
    final e = DateTime.tryParse(end?.toString() ?? '')?.toLocal();
    if (s == null) return '';
    return e == null ? formatClock(s) : '${formatClock(s)} – ${formatClock(e)}';
  }
}

class _SeminarStats {
  final int registered;
  final double rating;
  final int reviewCount;

  const _SeminarStats({
    required this.registered,
    required this.rating,
    required this.reviewCount,
  });
}
