import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../services/admin_activity_service.dart';
import 'auth_page.dart';
import 'edit_profile_page.dart';
import 'admin_activity_page.dart';
import 'admin_notification_settings_page.dart';
import 'admin_app_info_page.dart';
import 'notification_page.dart';
import '../services/notification_service.dart';
import 'help_center_page.dart';

const _navy = Color(0xFF0B1F3A);
const _blue = Color(0xFF2459E8);
const _bg = Color(0xFFF5F7FA);
const _softBlue = Color(0xFFEAF2FF);
const _muted = Color(0xFF64748B);

/// Halaman yang sama digunakan untuk user dan admin; role berasal dari home.
class ProfilePage extends StatefulWidget {
  final bool isAdmin;
  final VoidCallback? onMenu;

  const ProfilePage({super.key, required this.isAdmin, this.onMenu});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _loggingOut = false;

  Future<void> _openNotifications() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => const NotificationPage(),
      ),
    );
    NotificationService.refreshUnreadCount();
  }

  void _message(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'))],
      ),
    );
  }

Future<void> _account(ProfileData profile) async {
  if (!widget.isAdmin) {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfilePage(profile: profile),
      ),
    );

    if (!mounted || updated != true) return;

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profil berhasil diperbarui.'),
      ),
    );

    return;
  }

  showDialog<void>(

      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.isAdmin ? 'Informasi akun' : 'Akun saya'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _info('Nama lengkap', profile.name),
              _info('Email', profile.email),
              _info('Username', profile.username),
              _info('Nomor telepon', profile.phone),
              _info('Role', widget.isAdmin ? 'Administrator' : 'User'),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'))],
      ),
    );
  }

  Widget _info(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12, color: _muted)),
      const SizedBox(height: 3),
      SelectableText(value.isEmpty ? 'Belum tersedia' : value,
          style: const TextStyle(fontWeight: FontWeight.w600)),
    ]),
  );

  Future<void> _password() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _PasswordPage(isAdmin: widget.isAdmin),
      ),
    );
    if (!mounted || updated != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kata sandi berhasil diperbarui.')));
  }

  void _openHelpCenter() {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => const HelpCenterPage(),
    ),
  );
}

  void _showSecurityPrivacy() {
  final user = Supabase.instance.client.auth.currentUser;

  final email = user?.email ?? 'Email tidak tersedia';
  final verified = user?.emailConfirmedAt != null;

  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(20),
      ),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Keamanan & Privasi',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 18),

              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: const Text('Ubah Password'),
                subtitle: const Text(
                  'Perbarui password akun SIMINAR',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _password();
                },
              ),

              const Divider(),

              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: const Text('Status Email'),
                subtitle: Text(
                  '$email\n${verified ? "Email terverifikasi" : "Email belum terverifikasi"}',
                ),
                trailing: Icon(
                  verified
                      ? Icons.verified
                      : Icons.warning_amber,
                  color: verified ? Colors.green : Colors.orange,
                ),
              ),

              const Divider(),

              const ListTile(
                leading: Icon(Icons.privacy_tip_outlined),
                title: Text('Informasi Privasi'),
                subtitle: Text(
                  'Data akun dan aktivitas seminar digunakan '
                  'untuk mendukung layanan SIMINAR. '
                  'Informasi akun hanya dapat diakses sesuai '
                  'hak akses pengguna.',
                ),
              ),

              const SizedBox(height: 12),
            ],
          ),
        ),
      );
    },
  );
}

  void _openAdminActivity() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminActivityPage()),
    );
  }

  void _openAdminNotificationSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AdminNotificationSettingsPage(),
      ),
    );
  }

  void _openAppInfo() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminAppInfoPage()),
    );
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu masuk kembali untuk mengakses SIMINAR.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true),
              child: const Text('Keluar')),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _loggingOut = true);
    try {
      await AuthService.signOut();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => const AuthPage()), (_) => false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loggingOut = false);
      _message('Gagal keluar', AuthService.friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = widget.isAdmin;
    final profile = ProfileService.currentProfile();
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: _navy,
        centerTitle: true,
        title: Text(admin ? 'Profil Admin' : 'Profil', style: const TextStyle(
            fontSize: 18, fontWeight: FontWeight.w700)),
        leading: widget.onMenu == null ? null : IconButton(
            onPressed: widget.onMenu, icon: const Icon(Icons.menu)),
      ),
      body: SafeArea(
        top: false,
        child: profile == null
          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Sesi login tidak tersedia.'),
              TextButton(onPressed: () => Navigator.pushAndRemoveUntil(context,
                  MaterialPageRoute(builder: (_) => const AuthPage()), (_) => false),
                  child: const Text('Masuk kembali')),
            ]))
          : Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  _header(profile, admin),
                  const SizedBox(height: 14),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    clipBehavior: Clip.antiAlias,
                    child: Column(children: [
                      _menu(Icons.person_outline, admin ? 'Informasi akun' : 'Akun saya',
                          () => _account(profile)),
                      if (admin) ...[
                        _line(),
                        _menu(
                          Icons.verified_user_outlined,
                          'Keamanan & privasi',
                          _showSecurityPrivacy,
                        ),
                        _line(),
                        _menu(
                          Icons.notifications_none,
                          'Pengaturan notifikasi',
                          _openAdminNotificationSettings,
                        ),
                        _line(),
                        _menu(
                          Icons.history,
                          'Riwayat aktivitas',
                          _openAdminActivity,
                        ),
                        _line(),
                        _menu(
                          Icons.info_outline,
                          'Informasi aplikasi',
                          _openAppInfo,
                        ),
                      ] else ...[
                        _line(),
                        _menu(
                          Icons.notifications_none,
                          'Notifikasi',
                          _openNotifications,
                        ),  
                        _line(),
                        _menu(Icons.verified_user_outlined, 'Keamanan & privasi', _showSecurityPrivacy),
                        _line(),
                        _menu(
                          Icons.menu_book_outlined, 'Pusat bantuan', _openHelpCenter),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton(
                    onPressed: _loggingOut ? null : _logout,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: admin ? _blue : const Color(0xFFDC2626),
                      side: BorderSide(color: admin ? const Color(0xFFCFE0FF) : const Color(0xFFFFD7D7)),
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                    ),
                    child: Text(_loggingOut ? 'Memproses...' : (admin ? 'Keluar dari Admin' : 'Keluar'),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
      ),
    );
  }

  Widget _header(ProfileData profile, bool admin) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
    decoration: BoxDecoration(
      color: admin ? _navy : Colors.white,
      gradient: admin ? const LinearGradient(colors: [_navy, Color(0xFF132E59)],
          begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(children: [
      Container(
        width: 68, height: 68,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(23),
          gradient: const LinearGradient(colors: [_navy, _blue],
              begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        alignment: Alignment.center,
        child: Text(profile.initials, style: const TextStyle(
            color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
      ),
      const SizedBox(height: 12),
      Text(profile.name, textAlign: TextAlign.center, style: TextStyle(
          color: admin ? Colors.white : _navy, fontSize: 17, fontWeight: FontWeight.w600)),
      const SizedBox(height: 5),

      Text(
        admin
            ? profile.email
            : (profile.username.isEmpty
                ? profile.email
                : '@${profile.username}'),
        textAlign: TextAlign.center,
        style: TextStyle(
          color: admin ? const Color(0xFFB5C7EA) : _muted,
          fontSize: 11,
        ),
      ),

      
      if (admin) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFC7F7EF),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'ADMINISTRATOR',
            style: TextStyle(
              color: Color(0xFF007C70),
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    ]),
  );

  Widget _line() => const Divider(height: 1, thickness: 1, color: _bg);

  Widget _menu(IconData icon, String title, VoidCallback onTap) => ListTile(
    onTap: onTap,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
    leading: Container(
      width: 36, height: 36,
      decoration: BoxDecoration(color: _softBlue, borderRadius: BorderRadius.circular(11)),
      child: Icon(icon, color: _blue, size: 21),
    ),
    title: Text(title, style: const TextStyle(color: _navy, fontSize: 13, fontWeight: FontWeight.w600)),
    trailing: title == 'Notifikasi'
        ? ValueListenableBuilder<int>(
            valueListenable: NotificationService.unreadCount,
            builder: (context, count, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (count > 0)
                  Container(
                    width: 9,
                    height: 9,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                    ),
                  ),
                const Icon(Icons.chevron_right, color: Color(0xFFA0AEC0), size: 19),
              ],
            ),
          )
        : const Icon(Icons.chevron_right, color: Color(0xFFA0AEC0), size: 19),
  );
}

class _PasswordPage extends StatefulWidget {
  final bool isAdmin;

  const _PasswordPage({required this.isAdmin});

  @override
  State<_PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends State<_PasswordPage> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_loading || !_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ProfileService.changePassword(_password.text);

      // Catat perubahan kata sandi hanya untuk akun Admin.
      // Kegagalan pencatatan tidak membatalkan perubahan kata sandi.
      if (widget.isAdmin) {
        try {
          await AdminActivityService.log(
            activityType: 'password_updated',
            description: 'Admin memperbarui kata sandi akun.',
            referenceType: 'user',
            referenceId: Supabase.instance.client.auth.currentUser?.id,
          );
        } catch (_) {
          // Logging bersifat tambahan; proses utama tetap berhasil.
        }
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AuthService.friendlyError(e))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ubah kata sandi')),
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Form(key: _form, child: ListView(padding: const EdgeInsets.all(20), children: [
        const Text('Gunakan kata sandi baru minimal 8 karakter.'),
        const SizedBox(height: 20),
        TextFormField(controller: _password, obscureText: true, enabled: !_loading,
            decoration: const InputDecoration(labelText: 'Kata sandi baru', border: OutlineInputBorder()),
            validator: (value) => (value ?? '').length < 8 ? 'Minimal 8 karakter' : null),
        const SizedBox(height: 16),
        TextFormField(controller: _confirmation, obscureText: true, enabled: !_loading,
            decoration: const InputDecoration(labelText: 'Konfirmasi kata sandi', border: OutlineInputBorder()),
            validator: (value) => value != _password.text ? 'Kata sandi tidak sama' : null),
        const SizedBox(height: 20),
        FilledButton(onPressed: _loading ? null : _save,
            child: Text(_loading ? 'Menyimpan...' : 'Simpan kata sandi')),
      ])),
    ))),
  );
}
