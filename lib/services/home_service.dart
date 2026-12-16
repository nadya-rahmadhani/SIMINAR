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
    final organizerObj =
        json['organizer_profiles'] as Map<String, dynamic>?;

    final type =
        (json['event_type'] ?? 'offline').toString().toLowerCase();

    final rawLocation = type == 'online'
        ? (json['online_platform'] ?? 'Online • Zoom')
        : (json['location'] ?? 'Lokasi menyusul');

    return SeminarModel(
      seminarId: json['seminar_id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Tanpa Judul',
      categoryName:
          (categoryObj?['category_name'] ?? 'Umum').toString(),
      organizerName:
          (organizerObj?['organization_name'] ?? 'Penyelenggara')
              .toString(),
      posterUrl: json['poster']?.toString() ?? '',
      eventType: type,
      displayLocation: rawLocation.toString(),
      startDatetime:
          DateTime.tryParse(
            json['start_datetime']?.toString() ?? '',
          ) ??
          DateTime.now(),
      price: double.tryParse(
            json['price']?.toString() ?? '0',
          ) ??
          0,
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

  factory EnrolledSeminarModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final seminarObj =
        json['seminars'] as Map<String, dynamic>? ?? {};

    return EnrolledSeminarModel(
      registrationId:
          json['registration_id']?.toString() ?? '',
      paymentStatus:
          json['payment_status']?.toString() ??
          'menunggu_verifikasi',
      title:
          seminarObj['title']?.toString() ??
          'Seminar Terdaftar',
      posterUrl: seminarObj['poster']?.toString() ?? '',
      startDatetime:
          DateTime.tryParse(
            seminarObj['start_datetime']?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }
}

class HomeNotificationItem {
  final String notificationId;
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;

  HomeNotificationItem({
    required this.notificationId,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
  });

  factory HomeNotificationItem.fromJson(
    Map<String, dynamic> json,
  ) {
    return HomeNotificationItem(
      notificationId:
          json['notification_id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Notifikasi',
      message: json['message']?.toString() ?? '',
      isRead: json['is_read'] == true,
      createdAt:
          DateTime.tryParse(
            json['created_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }
}

class HomeDashboardData {
  final String fullName;
  final String? profilePicture;
  final List<HomeNotificationItem> notifications;
  final List<SeminarModel> recommendedSeminars;
  final EnrolledSeminarModel? latestEnrolledSeminar;
  final int activeManagedSeminarsCount;

  int get unreadNotificationCount =>
      notifications.where((n) => !n.isRead).length;

  HomeDashboardData({
    required this.fullName,
    this.profilePicture,
    required this.notifications,
    required this.recommendedSeminars,
    this.latestEnrolledSeminar,
    required this.activeManagedSeminarsCount,
  });
}

class HomeService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // =====================================================
  // FETCH HOME DASHBOARD
  // =====================================================

  Future<HomeDashboardData> fetchHomeDashboard({
    String? searchQuery,
    String? selectedCategory,
  }) async {
    final currentUser = _supabase.auth.currentUser;

    String fullName = 'Pengguna SIMINAR';
    String? profilePicture;
    List<HomeNotificationItem> notifications = [];
    EnrolledSeminarModel? enrolledSeminar;
    int managedCount = 0;

    if (currentUser != null) {
      await Future.wait([
        _fetchUserProfile(currentUser.id).then((res) {
          if (res != null) {
            fullName =
                res['full_name']?.toString() ?? fullName;

            profilePicture =
                res['profile_picture']?.toString();
          }
        }),

        _fetchNotifications(currentUser.id).then((res) {
          notifications = res;
        }),

        _fetchLatestEnrolled(currentUser.id).then((res) {
          enrolledSeminar = res;
        }),

        _fetchManagedCount(currentUser.id).then((res) {
          managedCount = res;
        }),
      ]);
    }

    final seminars = await fetchRecommendedSeminars(
      searchQuery: searchQuery,
      selectedCategory: selectedCategory,
    );

    return HomeDashboardData(
      fullName: fullName,
      profilePicture: profilePicture,
      notifications: notifications,
      recommendedSeminars: seminars,
      latestEnrolledSeminar: enrolledSeminar,
      activeManagedSeminarsCount: managedCount,
    );
  }

  // =====================================================
  // USER PROFILE
  // =====================================================

  Future<PostgrestMap?> _fetchUserProfile(
    String userId,
  ) async {
    try {
      return await _supabase
          .from('users')
          .select('full_name, profile_picture')
          .eq('user_id', userId)
          .maybeSingle();
    } catch (_) {
      return null;
    }
  }

  // =====================================================
  // NOTIFICATIONS
  // =====================================================

  Future<List<HomeNotificationItem>> _fetchNotifications(
    String userId,
  ) async {
    try {
      final res = await _supabase
          .from('notifications')
          .select(
            'notification_id, title, message, is_read, created_at',
          )
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(15);

      return res
          .map((e) => HomeNotificationItem.fromJson(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> markNotificationsAsRead() async {
    final uid = _supabase.auth.currentUser?.id;

    if (uid == null) return;

    try {
      await _supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', uid)
          .eq('is_read', false);
    } catch (_) {}
  }

  // =====================================================
  // LATEST ENROLLED SEMINAR
  // =====================================================

  Future<EnrolledSeminarModel?> _fetchLatestEnrolled(
    String userId,
  ) async {
    try {
      final regRes = await _supabase
          .from('registrations')
          .select(
            'registration_id, payment_status, '
            'seminars(title, poster, start_datetime)',
          )
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (regRes != null) {
        return EnrolledSeminarModel.fromJson(regRes);
      }
    } catch (_) {}

    return null;
  }

  // =====================================================
  // ACTIVE MANAGED SEMINARS
  // =====================================================

  Future<int> _fetchManagedCount(String userId) async {
    try {
      final now = DateTime.now().toUtc().toIso8601String();

      final managedRes = await _supabase
          .from('seminars')
          .select(
            'seminar_id, organizer_profiles!inner(user_id)',
          )
          .eq('organizer_profiles.user_id', userId)
          .isFilter('deleted_at', null)

          // Seminar yang sudah dipublikasikan atau berlangsung.
          .inFilter('status', ['published', 'ongoing'])

          // Seminar yang belum melewati waktu berakhir.
          .gt('end_datetime', now);

      return managedRes.length;
    } catch (error) {
      // Jika pengambilan data gagal, gunakan nilai default.
      return 0;
    }
  }

  // =====================================================
  // RECOMMENDED SEMINARS
  // =====================================================

  Future<List<SeminarModel>> fetchRecommendedSeminars({
    String? searchQuery,
    String? selectedCategory,
  }) async {
    try {
      final now = DateTime.now().toUtc().toIso8601String();

      var query = _supabase
          .from('seminars')
          .select(
            'seminar_id, title, poster, event_type, '
            'location, online_platform, start_datetime, '
            'price, categories!inner(category_name), '
            'organizer_profiles(organization_name)',
          )

          // Hanya menampilkan seminar aktif yang belum dihapus.
          .isFilter('deleted_at', null)
          .inFilter('status', ['published', 'ongoing'])
          .gt('end_datetime', now);

      // Filter kategori
      if (selectedCategory != null &&
          selectedCategory.isNotEmpty) {
        query = query.eq(
          'categories.category_name',
          selectedCategory,
        );
      }

      // Filter pencarian
      if (searchQuery != null &&
          searchQuery.trim().isNotEmpty) {
        query = query.ilike(
          'title',
          '%${searchQuery.trim()}%',
        );
      }

      final seminarRes = await query
          .order('start_datetime', ascending: true)
          .limit(10);

      return seminarRes
          .map((item) => SeminarModel.fromJson(item))
          .toList();
    } catch (_) {
      return [];
    }
  }
}
