import 'package:supabase_flutter/supabase_flutter.dart';

class SeminarModel {
  final String seminarId;
  final String title;
  final String categoryName;
  final String organizerName;
  final String posterUrl;
  final String eventType;
  final String displayLocation;
  final DateTime startDatetime;
  final double price;

  SeminarModel({
    required this.seminarId,
    required this.title,
    required this.categoryName,
    required this.organizerName,
    required this.posterUrl,
    required this.eventType,
    required this.displayLocation,
    required this.startDatetime,
    required this.price,
  });

  factory SeminarModel.fromJson(Map<String, dynamic> json) {
    final categoryObj = json['categories'] as Map<String, dynamic>?;
    final organizerObj = json['organizer_profiles'] as Map<String, dynamic>?;
    final type = (json['event_type'] ?? 'offline').toString().toLowerCase();

    final rawLocation = type == 'online'
        ? (json['online_platform'] ?? 'Online • Zoom')
        : (json['location'] ?? 'Lokasi menyusul');

    return SeminarModel(
      seminarId: json['seminar_id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Tanpa Judul',
      categoryName: (categoryObj?['category_name'] ?? 'Umum').toString(),
      organizerName:
          (organizerObj?['organization_name'] ?? 'Penyelenggara').toString(),
      posterUrl: json['poster']?.toString() ?? '',
      eventType: type,
      displayLocation: rawLocation.toString(),
      startDatetime:
          DateTime.tryParse(json['start_datetime']?.toString() ?? '') ??
              DateTime.now(),
      price: double.tryParse(json['price']?.toString() ?? '0') ?? 0,
    );
  }
}

class EnrolledSeminarModel {
  final String registrationId;
  final String paymentStatus;
  final String title;
  final String posterUrl;
  final DateTime startDatetime;

  EnrolledSeminarModel({
    required this.registrationId,
    required this.paymentStatus,
    required this.title,
    required this.posterUrl,
    required this.startDatetime,
  });

  factory EnrolledSeminarModel.fromJson(Map<String, dynamic> json) {
    final seminarObj = json['seminars'] as Map<String, dynamic>? ?? {};
    return EnrolledSeminarModel(
      registrationId: json['registration_id']?.toString() ?? '',
      paymentStatus:
          json['payment_status']?.toString() ?? 'menunggu_verifikasi',
      title: seminarObj['title']?.toString() ?? 'Designing Products People Love',
      posterUrl: seminarObj['poster']?.toString() ?? '',
      startDatetime:
          DateTime.tryParse(seminarObj['start_datetime']?.toString() ?? '') ??
              DateTime(2025, 5, 31, 9, 0),
    );
  }
}

class HomeDashboardData {
  final String fullName;
  final String? profilePicture;
  final int unreadNotificationCount;
  final List<SeminarModel> recommendedSeminars;
  final EnrolledSeminarModel? latestEnrolledSeminar;
  final int activeManagedSeminarsCount;

  HomeDashboardData({
    required this.fullName,
    this.profilePicture,
    required this.unreadNotificationCount,
    required this.recommendedSeminars,
    this.latestEnrolledSeminar,
    required this.activeManagedSeminarsCount,
  });
}

class HomeService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<HomeDashboardData> fetchHomeDashboard({
    String? searchQuery,
    String? selectedCategory,
  }) async {
    final currentUser = _supabase.auth.currentUser;

    String fullName = 'Aditya Pratama';
    String? profilePicture;
    int unreadNotifCount = 0;

    if (currentUser != null) {
      try {
        final userRes = await _supabase
            .from('users')
            .select('full_name, profile_picture')
            .eq('user_id', currentUser.id)
            .maybeSingle();

        if (userRes != null) {
          fullName = userRes['full_name']?.toString() ?? fullName;
          profilePicture = userRes['profile_picture']?.toString();
        }

        final notifRes = await _supabase
            .from('notifications')
            .select('notification_id')
            .eq('user_id', currentUser.id)
            .eq('is_read', false);

        unreadNotifCount = (notifRes as List).length;
      } catch (_) {}
    }

    List<SeminarModel> seminars = [];
    try {
      var query = _supabase
          .from('seminars')
          .select(
            'seminar_id, title, poster, event_type, location, online_platform, start_datetime, price, categories!inner(category_name), organizer_profiles(organization_name)',
          )
          .eq('status', 'aktif');

      if (selectedCategory != null && selectedCategory.isNotEmpty) {
        query = query.eq('categories.category_name', selectedCategory);
      }

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        query = query.ilike('title', '%${searchQuery.trim()}%');
      }

      final seminarRes =
          await query.order('start_datetime', ascending: true).limit(10);

      seminars = (seminarRes as List)
          .map((item) => SeminarModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      seminars = _fallbackSeminars();
    }

    if (seminars.isEmpty &&
        (searchQuery == null || searchQuery.isEmpty) &&
        selectedCategory == null) {
      seminars = _fallbackSeminars();
    }

    EnrolledSeminarModel? enrolledSeminar;
    if (currentUser != null) {
      try {
        final regRes = await _supabase
            .from('registrations')
            .select(
              'registration_id, payment_status, seminars(title, poster, start_datetime)',
            )
            .eq('user_id', currentUser.id)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        if (regRes != null) {
          enrolledSeminar = EnrolledSeminarModel.fromJson(regRes);
        }
      } catch (_) {}
    }

    enrolledSeminar ??= EnrolledSeminarModel(
      registrationId: 'demo-reg-1',
      paymentStatus: 'menunggu_verifikasi',
      title: 'Designing Products People Love',
      posterUrl:
          'https://images.unsplash.com/photo-1505373877841-8d25f7d46678?w=800',
      startDatetime: DateTime(2025, 5, 31, 9, 0),
    );

    int managedCount = 2;
    if (currentUser != null) {
      try {
        final managedRes = await _supabase
            .from('seminars')
            .select('seminar_id, organizer_profiles!inner(user_id)')
            .eq('organizer_profiles.user_id', currentUser.id)
            .eq('status', 'aktif');

        managedCount = (managedRes as List).length;
      } catch (_) {}
    }

    return HomeDashboardData(
      fullName: fullName,
      profilePicture: profilePicture,
      unreadNotificationCount: unreadNotifCount,
      recommendedSeminars: seminars,
      latestEnrolledSeminar: enrolledSeminar,
      activeManagedSeminarsCount: managedCount,
    );
  }

  List<SeminarModel> _fallbackSeminars() {
    return [
      SeminarModel(
        seminarId: 'demo-1',
        title: 'Future of AI & Human Creativity',
        categoryName: 'Teknologi',
        organizerName: 'Digital Indonesia',
        posterUrl:
            'https://images.unsplash.com/photo-1540575467063-178a50c2df87?w=800',
        eventType: 'offline',
        displayLocation: 'Jakarta Convention Center',
        startDatetime: DateTime(2025, 5, 24, 9, 0),
        price: 150000,
      ),
      SeminarModel(
        seminarId: 'demo-2',
        title: 'Designing Products People Love',
        categoryName: 'Desain',
        organizerName: 'UXID Community',
        posterUrl:
            'https://images.unsplash.com/photo-1505373877841-8d25f7d46678?w=800',
        eventType: 'online',
        displayLocation: 'Online • Zoom',
        startDatetime: DateTime(2025, 5, 31, 9, 0),
        price: 0,
      ),
    ];
  }
}