
import 'package:flutter/material.dart';

import '../services/notification_service.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final NotificationService _service = NotificationService();

  late Future<List<AppNotification>> _future;

  bool _markingAll = false;
  final Set<int> _markingIds = {};

  static const Color _navy = Color(0xFF0B1F3A);
  static const Color _blue = Color(0xFF2459E8);
  static const Color _bg = Color(0xFFF5F7FA);
  static const Color _muted = Color(0xFF64748B);

  @override
  void initState() {
    super.initState();
    _future = _service.getMyNotifications();
  }

  Future<void> _refresh() async {
    final next = _service.getMyNotifications();

    setState(() {
      _future = next;
    });

    await next;
  }

  Future<void> _markRead(AppNotification item) async {
    if (item.isRead || _markingIds.contains(item.id)) return;

    setState(() {
      _markingIds.add(item.id);
    });

    try {
      await _service.markAsRead(item.id);
      await _refresh();
    } catch (e) {
      if (mounted) _showMessage('Gagal memperbarui notifikasi: $e');
    } finally {
      if (mounted) {
        setState(() {
          _markingIds.remove(item.id);
        });
      }
    }
  }

  Future<void> _markAllRead() async {
    if (_markingAll) return;

    setState(() => _markingAll = true);

    try {
      await _service.markAllAsRead();
      await _refresh();
    } catch (e) {
      if (mounted) _showMessage('Gagal memperbarui notifikasi: $e');
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  IconData _iconFor(String type) {
    final value = type.toLowerCase();

    if (value.contains('registration') ||
        value.contains('pendaftaran')) {
      return Icons.event_available_rounded;
    }

    if (value.contains('payment') ||
        value.contains('pembayaran')) {
      return Icons.payments_outlined;
    }

    if (value.contains('certificate') ||
        value.contains('sertifikat')) {
      return Icons.workspace_premium_outlined;
    }

    if (value.contains('material') ||
        value.contains('materi')) {
      return Icons.menu_book_outlined;
    }

    if (value.contains('report') ||
        value.contains('laporan')) {
      return Icons.flag_outlined;
    }

    return Icons.notifications_active_outlined;
  }

  Color _colorFor(String type) {
    final value = type.toLowerCase();

    if (value.contains('payment') ||
        value.contains('pembayaran')) {
      return const Color(0xFF159B64);
    }

    if (value.contains('certificate') ||
        value.contains('sertifikat')) {
      return const Color(0xFFD97706);
    }

    if (value.contains('report') ||
        value.contains('laporan')) {
      return const Color(0xFFDC2626);
    }

    return _blue;
  }

  String _timeAgo(DateTime date) {
    final difference = DateTime.now().difference(date);

    if (difference.inSeconds < 60) return 'Baru saja';

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} menit lalu';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours} jam lalu';
    }

    if (difference.inDays < 7) {
      return '${difference.inDays} hari lalu';
    }

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Widget _emptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: const [
        SizedBox(height: 110),
        Icon(
          Icons.notifications_off_outlined,
          size: 65,
          color: Color(0xFFCBD5E1),
        ),
        SizedBox(height: 16),
        Center(
          child: Text(
            'Belum ada notifikasi',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(height: 7),
        Center(
          child: Text(
            'Notifikasi aktivitas seminar kamu\nakan muncul di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _muted,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _notificationCard(AppNotification item) {
    final color = _colorFor(item.type);
    final busy = _markingIds.contains(item.id);

    return Material(
      color: item.isRead ? Colors.white : const Color(0xFFEFF6FF),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: busy ? null : () => _markRead(item),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  _iconFor(item.type),
                  color: color,
                  size: 22,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        color: _navy,
                        fontSize: 13,
                        fontWeight: item.isRead
                            ? FontWeight.w500
                            : FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      item.message,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 9),

                    Text(
                      _timeAgo(item.createdAt),
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              if (busy)
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                  ),
                )
              else if (!item.isRead)
                Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: _blue,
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
    return Scaffold(
      backgroundColor: _bg,

      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _navy,
        surfaceTintColor: Colors.white,
        centerTitle: true,
        title: const Text(
          'Notifikasi',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: FutureBuilder<List<AppNotification>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: _blue),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 45,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Notifikasi gagal dimuat.',
                      style: TextStyle(
                        color: _navy,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _refresh,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final items = snapshot.data ?? [];

          final unreadCount =
              items.where((item) => !item.isRead).length;

          return Column(
            children: [
              if (items.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        unreadCount == 0
                            ? 'Semua sudah dibaca'
                            : '$unreadCount belum dibaca',
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 12,
                        ),
                      ),

                      if (unreadCount > 0)
                        TextButton(
                          onPressed: _markingAll
                              ? null
                              : _markAllRead,
                          child: Text(
                            _markingAll
                                ? 'Memproses...'
                                : 'Tandai semua dibaca',
                            style: const TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

              Expanded(
                child: RefreshIndicator(
                  color: _blue,
                  onRefresh: _refresh,
                  child: items.isEmpty
                      ? _emptyState()
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            16, 8, 16, 24,
                          ),
                          physics:
                              const AlwaysScrollableScrollPhysics(),
                          itemCount: items.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) =>
                              _notificationCard(items[index]),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}