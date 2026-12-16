import 'package:flutter/material.dart';

import '../services/notification_service.dart';
import '../widgets/admin_ui.dart';
import 'admin_notification_settings_page.dart';

class AdminNotificationsPage extends StatefulWidget {
  final ValueChanged<int>? onNavigate;

  const AdminNotificationsPage({super.key, this.onNavigate});

  @override
  State<AdminNotificationsPage> createState() => _AdminNotificationsPageState();
}

class _AdminNotificationsPageState extends State<AdminNotificationsPage> {
  final _service = NotificationService();
  late Future<List<AppNotification>> _future;
  bool _markingAll = false;

  @override
  void initState() {
    super.initState();
    _future = _service.getMyNotifications();
  }

  Future<void> _reload() async {
    final next = _service.getMyNotifications();
    setState(() {
      _future = next;
    });
    try {
      await next;
    } catch (_) {}
  }

  int? _targetTab(String type) {
    final t = type.toLowerCase();
    if (t.contains('report') || t.contains('organizer')) return 1;
    if (t.contains('ticket') || t.contains('support')) return 2;
    return null;
  }

  Future<void> _open(AppNotification n) async {
    if (!n.isRead) {
      try {
        await _service.markAsRead(n.id);
      } catch (_) {
        if (mounted) showAdminMessage(context, 'Gagal memperbarui notifikasi.');
      }
    }
    if (!mounted) return;
    final target = _targetTab(n.type);
    if (target != null && widget.onNavigate != null) {
      widget.onNavigate!(target);
    } else {
      await _reload();
    }
  }

  Future<void> _markAll() async {
    if (_markingAll) return;
    setState(() => _markingAll = true);
    try {
      await _service.markAllAsRead();
      await _reload();
    } catch (_) {
      if (mounted) showAdminMessage(context, 'Gagal memperbarui notifikasi.');
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  IconData _icon(String type) {
    final t = type.toLowerCase();
    if (t.contains('report')) return Icons.flag_outlined;
    if (t.contains('ticket') || t.contains('support')) {
      return Icons.chat_bubble_outline;
    }
    if (t.contains('organizer')) return Icons.verified_user_outlined;
    if (t.contains('payment')) return Icons.payments_outlined;
    return Icons.notifications_none_rounded;
  }

  Widget _tile(AppNotification n) {
    return AdminCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => _open(n),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AdminColors.avatar,
                  shape: BoxShape.circle,
                ),
                child: Icon(_icon(n.type), size: 19, color: AdminColors.navy),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.title,
                      style: TextStyle(
                        color: AdminColors.navy,
                        fontSize: 12.5,
                        fontWeight: n.isRead
                            ? FontWeight.w500
                            : FontWeight.w700,
                      ),
                    ),
                    if (n.message.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        n.message,
                        style: const TextStyle(
                          color: AdminColors.muted,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      adminShortDate(n.createdAt),
                      style: const TextStyle(
                        color: AdminColors.blue,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              if (!n.isRead)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 4, left: 8),
                  decoration: const BoxDecoration(
                    color: AdminColors.blue,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          AdminPageTitle(
            title: 'Notifikasi',
            subtitle: 'Informasi terbaru untuk admin.',
            trailing: IconButton(
              tooltip: 'Pengaturan notifikasi',
              icon: const Icon(Icons.tune_rounded, color: AdminColors.navy),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdminNotificationSettingsPage(),
                ),
              ),
            ),
          ),
          FutureBuilder<List<AppNotification>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done &&
                  !snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.only(top: 60),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snap.hasError) {
                return AdminEmptyState(
                  icon: Icons.cloud_off_outlined,
                  message: 'Gagal memuat notifikasi.',
                  onRetry: _reload,
                );
              }
              final items = snap.data ?? [];
              if (items.isEmpty) {
                return const AdminEmptyState(
                  icon: Icons.notifications_none_rounded,
                  message: 'Belum ada notifikasi.',
                );
              }
              final hasUnread = items.any((n) => !n.isRead);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasUnread)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _markingAll ? null : _markAll,
                        child: const Text('Tandai semua dibaca'),
                      ),
                    ),
                  ...items.map(_tile),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
