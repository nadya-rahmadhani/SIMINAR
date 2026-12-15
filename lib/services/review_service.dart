
import 'package:supabase_flutter/supabase_flutter.dart';

class ReviewService {
  final SupabaseClient _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _toMapList(dynamic data) {
    if (data == null) return [];

    if (data is List) {
      return data
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    }

    if (data is Map) {
      return [Map<String, dynamic>.from(data)];
    }

    return [];
  }

  // Mengambil seminar milik penyelenggara yang sedang login.
  Future<List<Map<String, dynamic>>> _fetchOrganizerSeminars({
    int? seminarId,
  }) async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      throw Exception('Pengguna belum login.');
    }

    final organizer = await _supabase
        .from('organizer_profiles')
        .select('organizer_id')
        .eq('user_id', currentUser.id)
        .maybeSingle();

    if (organizer == null) {
      throw Exception('Profil penyelenggara tidak ditemukan.');
    }

    final organizerId = organizer['organizer_id'];

    var query = _supabase.from('seminars').select('''
      seminar_id,
      title,
      start_datetime,
      end_datetime,
      registrations (
        registration_id,
        registration_status,
        users (
          full_name,
          username
        ),
        reviews (
          review_id,
          rating,
          review_text,
          review_date
        )
      )
    ''').eq('organizer_id', organizerId);

    if (seminarId != null) {
      query = query.eq('seminar_id', seminarId);
    }

    final response = await query.order(
      'start_datetime',
      ascending: false,
    );

    return _toMapList(response);
  }

  // Mengolah data seminar dan menghitung statistik ulasan.
  Map<String, dynamic> _processSeminar(
    Map<String, dynamic> seminar,
  ) {
    final registrations = _toMapList(seminar['registrations']);

    final List<Map<String, dynamic>> reviews = [];

    for (final registration in registrations) {
      final registrationReviews = _toMapList(
        registration['reviews'],
      );

      final userData = registration['users'];

      final user = userData is Map
          ? Map<String, dynamic>.from(userData)
          : {};

      final participantName =
          user['full_name'] ?? user['username'] ?? 'Peserta';

      for (final review in registrationReviews) {
        reviews.add({
          ...review,
          'registration_id': registration['registration_id'],
          'participant_name': participantName,
        });
      }
    }

    final ratingDistribution = {
      '1': 0,
      '2': 0,
      '3': 0,
      '4': 0,
      '5': 0,
    };

    double totalRating = 0;
    int positiveReviews = 0;

    for (final review in reviews) {
      final rating = (review['rating'] as num).toInt();

      totalRating += rating;

      ratingDistribution[rating.toString()] =
          (ratingDistribution[rating.toString()] ?? 0) + 1;

      if (rating >= 4) {
        positiveReviews++;
      }
    }

    final totalReviews = reviews.length;

    final averageRating = totalReviews == 0
        ? 0.0
        : totalRating / totalReviews;

    final positivePercentage = totalReviews == 0
        ? 0.0
        : (positiveReviews / totalReviews) * 100;

    return {
      'seminar_id': seminar['seminar_id'],
      'title': seminar['title'],
      'start_datetime': seminar['start_datetime'],
      'end_datetime': seminar['end_datetime'],
      'total_reviews': totalReviews,
      'average_rating': averageRating,
      'positive_percentage': positivePercentage,
      'rating_distribution': ratingDistribution,
      'reviews': reviews,
    };
  }

  // Mengambil seluruh seminar beserta ringkasan ulasannya.
  Future<List<Map<String, dynamic>>> fetchSeminarReviewSummaries() async {
    final seminars = await _fetchOrganizerSeminars();

    return seminars.map(_processSeminar).toList();
  }

  // Mengambil analitik ulasan untuk satu seminar.
  Future<Map<String, dynamic>> fetchSeminarReviewDetail(
    int seminarId,
  ) async {
    final seminars = await _fetchOrganizerSeminars(
      seminarId: seminarId,
    );

    if (seminars.isEmpty) {
      throw Exception('Seminar tidak ditemukan.');
    }

    return _processSeminar(seminars.first);
  }
}
