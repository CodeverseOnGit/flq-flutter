import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../services/supabase_service.dart';
import '../../models/models.dart';
import '../../store/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/shared_widgets.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _notifications = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final userId = context.read<AppState>().user?.id;
    if (userId == null) return;
    try {
      final notifs = await SupabaseService.getNotifications(userId);
      if (mounted) setState(() { _notifications = notifs; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markAllRead() async {
    final appState = context.read<AppState>();
    final userId = appState.user?.id;
    if (userId == null) return;
    await SupabaseService.markAllNotificationsRead(userId);
    await appState.markAllRead();
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All marked as read')));
    }
  }

  Future<void> _markOneRead(AppNotification n) async {
    if (n.read) return;
    await SupabaseService.markNotificationRead(n.id);
    setState(() {
      final idx = _notifications.indexWhere((x) => x.id == n.id);
      if (idx != -1) {
        _notifications[idx] = AppNotification(
          id: n.id,
          userId: n.userId,
          message: n.message,
          read: true,
          createdAt: n.createdAt,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final unread = _notifications.where((n) => !n.read).length;

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('🔔 Notifications'),
        backgroundColor: AppColors.cream,
        elevation: 0,
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(
              color: AppColors.warmOrange))
          : RefreshIndicator(
              onRefresh: _load,
              color: AppColors.warmOrange,
              child: _notifications.isEmpty
                  ? const EmptyState(
                      emoji: '🔔',
                      title: 'No notifications yet',
                      subtitle:
                          'When family members share stories or complete quests, you\'ll hear about it here.',
                    )
                  : Column(
                      children: [
                        if (unread > 0)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            color: AppColors.warmOrange.withOpacity(0.08),
                            child: Text(
                              '$unread unread notification${unread == 1 ? '' : 's'}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.warmOrangeDark,
                              ),
                            ),
                          ),
                        Expanded(
                          child: ListView.separated(
                            physics:
                                const AlwaysScrollableScrollPhysics(),
                            itemCount: _notifications.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final n = _notifications[i];
                              return _NotificationTile(
                                notification: n,
                                onTap: () => _markOneRead(n),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
            ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _NotificationTile({
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: notification.read
            ? Colors.transparent
            : AppColors.warmOrange.withOpacity(0.04),
        padding: const EdgeInsets.symmetric(
            horizontal: 20, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: CircleAvatar(
                radius: 5,
                backgroundColor: notification.read
                    ? AppColors.creamDarker
                    : AppColors.warmOrange,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.message,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      fontWeight: notification.read
                          ? FontWeight.w400
                          : FontWeight.w600,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    timeago.format(notification.createdAt),
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            if (!notification.read)
              Container(
                margin: const EdgeInsets.only(left: 10),
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.warmOrange,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('New',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700)),
              ),
          ],
        ),
      ),
    );
  }
}
