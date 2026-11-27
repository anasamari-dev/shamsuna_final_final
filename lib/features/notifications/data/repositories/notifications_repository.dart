import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_notification.dart';

/// يقرأ إشعارات المستخدم الحالي فقط، وتتحقق RLS من الملكية.
class NotificationsRepository {
  NotificationsRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<AppNotification>> fetchMine() async {
    final rows = await _client
        .from('app_notifications')
        .select(
          'notification_id, recipient_id, suggestion_id, notification_type, '
          'title, body, is_read, created_at',
        )
        .order('created_at', ascending: false);

    return rows
        .map((row) => AppNotification.fromMap(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  Future<int> unreadCount() async {
    final response = await _client
        .from('app_notifications')
        .select('notification_id')
        .eq('is_read', false)
        .count(CountOption.exact);

    return response.count;
  }

  Future<void> markAsRead(int notificationId) async {
    await _client.rpc(
      'mark_notification_read',
      params: {'p_notification_id': notificationId},
    );
  }

  /// يستمع إلى الإشعارات الجديدة الخاصة بالمستخدم الحالي لحظيًا.
  Stream<AppNotification> watchMine() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      return const Stream<AppNotification>.empty();
    }

    final controller = StreamController<AppNotification>();
    final channel = _client.channel('app_notifications_realtime_$userId');

    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'app_notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'recipient_id',
            value: userId,
          ),
          callback: (payload) {
            if (controller.isClosed) return;
            controller.add(
              AppNotification.fromMap(
                Map<String, dynamic>.from(payload.newRecord),
              ),
            );
          },
        )
        .subscribe();

    controller.onCancel = () async {
      await _client.removeChannel(channel);
      await controller.close();
    };

    return controller.stream;
  }
}
