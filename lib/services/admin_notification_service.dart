import 'package:supabase_flutter/supabase_flutter.dart';

class AdminNotificationPreferences {
  final bool seminarReports;
  final bool userActivity;
  final bool systemUpdates;

  const AdminNotificationPreferences({
    this.seminarReports = true,
    this.userActivity = true,
    this.systemUpdates = true,
  });

  factory AdminNotificationPreferences.fromMap(Map<String, dynamic> map) {
    return AdminNotificationPreferences(
      seminarReports: map['seminar_reports'] as bool? ?? true,
      userActivity: map['user_activity'] as bool? ?? true,
      systemUpdates: map['system_updates'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap(String userId) => {
        'user_id': userId,
        'seminar_reports': seminarReports,
        'user_activity': userActivity,
        'system_updates': systemUpdates,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  AdminNotificationPreferences copyWith({
    bool? seminarReports,
    bool? userActivity,
    bool? systemUpdates,
  }) {
    return AdminNotificationPreferences(
      seminarReports: seminarReports ?? this.seminarReports,
      userActivity: userActivity ?? this.userActivity,
      systemUpdates: systemUpdates ?? this.systemUpdates,
    );
  }
}

class AdminNotificationService {
  static SupabaseClient get _client => Supabase.instance.client;

  static Future<AdminNotificationPreferences> fetch() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Sesi login tidak tersedia. Silakan masuk kembali.');
    }

    final row = await _client
        .from('admin_notification_preferences')
        .select(
          'seminar_reports, user_activity, system_updates',
        )
        .eq('user_id', user.id)
        .maybeSingle();

    if (row == null) return const AdminNotificationPreferences();
    return AdminNotificationPreferences.fromMap(row);
  }

  static Future<void> save(
    AdminNotificationPreferences preferences,
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Sesi login tidak tersedia. Silakan masuk kembali.');
    }

    await _client
        .from('admin_notification_preferences')
        .upsert(preferences.toMap(user.id), onConflict: 'user_id');
  }
}