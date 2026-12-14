import 'package:supabase_flutter/supabase_flutter.dart';

class AdminActivity {
  final String activityType;
  final String description;
  final String? referenceType;
  final String? referenceId;
  final DateTime? createdAt;

  const AdminActivity({
    required this.activityType,
    required this.description,
    this.referenceType,
    this.referenceId,
    this.createdAt,
  });

  factory AdminActivity.fromMap(Map<String, dynamic> map) {
    return AdminActivity(
      activityType: map['activity_type']?.toString() ?? 'Aktivitas',
      description: map['activity_description']?.toString() ?? '',
      referenceType: map['reference_type']?.toString(),
      referenceId: map['reference_id']?.toString(),
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? ''),
    );
  }
}

class AdminActivityService {
  static SupabaseClient get _client => Supabase.instance.client;

  static Future<List<AdminActivity>> fetchMyActivities() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Sesi login tidak tersedia. Silakan masuk kembali.');
    }

    final response = await _client
        .from('admin_activity_logs')
        .select(
          'activity_type, activity_description, reference_type, reference_id, created_at',
        )
        .eq('admin_id', user.id)
        .order('created_at', ascending: false)
        .limit(100);

    return (response as List)
        .map((row) => AdminActivity.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  static Future<void> log({
    required String activityType,
    required String description,
    String? referenceType,
    String? referenceId,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    await _client.from('admin_activity_logs').insert({
      'admin_id': user.id,
      'activity_type': activityType,
      'activity_description': description,
      'reference_type': referenceType,
      'reference_id': referenceId,
    });
  }
}