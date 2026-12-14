import 'package:flutter/material.dart';

import '../services/admin_notification_service.dart';

class AdminNotificationSettingsPage extends StatefulWidget {
  const AdminNotificationSettingsPage({super.key});

  @override
  State<AdminNotificationSettingsPage> createState() =>
      _AdminNotificationSettingsPageState();
}

class _AdminNotificationSettingsPageState
    extends State<AdminNotificationSettingsPage> {
  bool _loading = true;
  bool _saving = false;
  bool _seminarReports = true;
  bool _userActivity = true;
  bool _systemUpdates = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final preferences = await AdminNotificationService.fetch();
      if (!mounted) return;
      setState(() {
        _seminarReports = preferences.seminarReports;
        _userActivity = preferences.userActivity;
        _systemUpdates = preferences.systemUpdates;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      await AdminNotificationService.save(
        AdminNotificationPreferences(
          seminarReports: _seminarReports,
          userActivity: _userActivity,
          systemUpdates: _systemUpdates,
        ),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preferensi notifikasi berhasil disimpan.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan pengaturan: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _setting({
    required String title,
    required String description,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      value: value,
      onChanged: _saving ? null : onChanged,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(description),
      activeThumbColor: const Color(0xFF2459E8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Pengaturan notifikasi'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0B1F3A),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 42, color: Colors.red),
                        const SizedBox(height: 12),
                        const Text(
                          'Pengaturan notifikasi belum dapat dimuat.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11, color: Colors.blueGrey),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(onPressed: _load, child: const Text('Coba lagi')),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Preferensi Admin',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0B1F3A),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Pilih jenis aktivitas yang ingin kamu terima pemberitahuannya.',
                            style: TextStyle(color: Colors.blueGrey),
                          ),
                          const SizedBox(height: 12),
                          _setting(
                            title: 'Laporan seminar',
                            description: 'Pemberitahuan ketika ada laporan seminar baru.',
                            value: _seminarReports,
                            onChanged: (v) => setState(() => _seminarReports = v),
                          ),
                          const Divider(height: 1),
                          _setting(
                            title: 'Aktivitas pengguna',
                            description: 'Pemberitahuan terkait aktivitas akun pengguna.',
                            value: _userActivity,
                            onChanged: (v) => setState(() => _userActivity = v),
                          ),
                          const Divider(height: 1),
                          _setting(
                            title: 'Pembaruan sistem',
                            description: 'Pemberitahuan mengenai informasi dan pembaruan SIMINAR.',
                            value: _systemUpdates,
                            onChanged: (v) => setState(() => _systemUpdates = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2459E8),
                        minimumSize: const Size.fromHeight(50),
                      ),
                      child: Text(_saving ? 'Menyimpan...' : 'Simpan pengaturan'),
                    ),
                  ],
                ),
    );
  }
}