
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';

class ProfileData {
  final String name;
  final String email;
  final String username;
  final String phone;

  const ProfileData({
    required this.name,
    required this.email,
    required this.username,
    required this.phone,
  });

  String get initials => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) =>
          String.fromCharCode(part.runes.first).toUpperCase())
      .join();
}

class ProfileService {
  static SupabaseClient get _client =>
      Supabase.instance.client;

  // Mengambil data profil pengguna
  static ProfileData? currentProfile() {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final metadata =
        user.userMetadata ?? <String, dynamic>{};

    String read(String key) =>
        metadata[key]?.toString().trim() ?? '';

    final email = user.email ?? '';
    final username = read('username');
    final name = read('full_name');
    final phone = read('phone_number');

    return ProfileData(
      name: name.isNotEmpty
          ? name
          : (username.isNotEmpty
              ? username
              : (email.isNotEmpty
                  ? email.split('@').first
                  : 'Pengguna SIMINAR')),
      email: email,
      username: username,
      phone: phone.isNotEmpty
          ? phone
          : (user.phone ?? ''),
    );
  }

  // Memperbarui data profil pengguna
  static Future<void> updateProfile({
    required String fullName,
    required String phone,
  }) async {
    await _client.auth.updateUser(
      UserAttributes(
        data: {
          'full_name': fullName.trim(),
          'phone_number': AuthService.normalizePhone(phone),
        },
      ),
    );
  }

  // Mengubah kata sandi
  static Future<void> changePassword(String password) async {
    await _client.auth.updateUser(
      UserAttributes(password: password),
    );
  }
}
