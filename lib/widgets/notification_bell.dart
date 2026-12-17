import 'package:flutter/material.dart';

import '../pages/notification_page.dart';
import '../services/notification_service.dart';

class NotificationBellButton extends StatefulWidget {
  final Color? color;
  final double size;
  final IconData icon;
  final EdgeInsetsGeometry? padding;

  const NotificationBellButton({
    super.key,
    this.color,
    this.size = 24,
    this.icon = Icons.notifications_none_rounded,
    this.padding,
  });

  @override
  State<NotificationBellButton> createState() => _NotificationBellButtonState();
}

class _NotificationBellButtonState extends State<NotificationBellButton> {
  @override
  void initState() {
    super.initState();
    NotificationService.refreshUnreadCount();
  }

  Future<void> _open() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => const NotificationPage()),
    );
    NotificationService.refreshUnreadCount();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: NotificationService.unreadCount,
      builder: (context, count, _) {
        return IconButton(
          tooltip: 'Notifikasi',
          padding: widget.padding,
          onPressed: _open,
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(widget.icon, color: widget.color, size: widget.size),
              if (count > 0)
                Positioned(
                  top: 0,
                  right: 1,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.3),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
