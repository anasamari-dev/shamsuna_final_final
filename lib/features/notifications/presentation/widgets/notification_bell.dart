import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models/app_notification.dart';
import '../../data/repositories/notifications_repository.dart';
import '../pages/notifications_page.dart';

/// زر الجرس الذي يفتح السلة ويعرض عدد الإشعارات غير المقروءة لحظيًا.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key, required this.isAdmin});

  final bool isAdmin;

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final NotificationsRepository _repository = NotificationsRepository();
  StreamSubscription<AppNotification>? _subscription;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadUnreadCount();
    _subscription = _repository.watchMine().listen(
      _handleIncomingNotification,
      onError: (_) {},
    );
  }

  Future<void> _loadUnreadCount() async {
    try {
      final count = await _repository.unreadCount();
      if (mounted) {
        setState(() => _unreadCount = count);
      }
    } catch (_) {
      // لا نوقف التطبيق إذا تعذر جلب العدد الأولي.
    }
  }

  void _handleIncomingNotification(AppNotification notification) {
    if (!mounted) return;

    setState(() => _unreadCount++);
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          content: Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 3),
                Text(notification.body),
              ],
            ),
          ),
          action: SnackBarAction(label: 'عرض', onPressed: _openInbox),
        ),
      );
  }

  Future<void> _openInbox() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationsPage(isAdmin: widget.isAdmin),
      ),
    );
    await _loadUnreadCount();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'الإشعارات',
      onPressed: _openInbox,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.notifications_none_rounded),
          if (_unreadCount > 0)
            Positioned(
              top: -5,
              left: -7,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: const BoxDecoration(
                  color: Colors.redAccent,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _unreadCount > 99 ? '99+' : '$_unreadCount',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
