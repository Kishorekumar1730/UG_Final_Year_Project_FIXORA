import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../services/realtime_sync_service.dart';
import '../../theme/fixora_colors.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<ExpertNotificationItem> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await ExpertRealtimeSyncService().fetchNotifications();
      if (!mounted) return;
      setState(() {
        _notifications = res.items;
        _unreadCount = res.unreadCount;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load notifications from FIXORA backend.';
        _isLoading = false;
      });
    }
  }

  Future<void> _markAllRead() async {
    try {
      await ExpertRealtimeSyncService().markAllAsRead();
      if (!mounted) return;
      setState(() {
        _unreadCount = 0;
        _notifications = _notifications
            .map(
              (n) => ExpertNotificationItem(
                id: n.id,
                eventType: n.eventType,
                title: n.title,
                body: n.body,
                bookingId: n.bookingId,
                bookingReference: n.bookingReference,
                isRead: true,
                createdAt: n.createdAt,
              ),
            )
            .toList();
      });
    } catch (_) {}
  }

  Future<void> _onTapNotification(ExpertNotificationItem item) async {
    if (!item.isRead) {
      try {
        await ExpertRealtimeSyncService().markAsRead(item.id);
        await _loadNotifications();
      } catch (_) {}
    }
    if (!mounted) return;
    if (item.bookingReference != null && item.bookingReference!.isNotEmpty) {
      Navigator.of(context).pushNamed('/requests');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.primaryDarkTeal,
        title: const Text('Notifications'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.copperGold),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markAllRead,
              child: Text(
                'Mark all',
                style: TextStyle(
                  color: colors.copperGold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: colors.copperGold,
          backgroundColor: colors.cardBg,
          onRefresh: _loadNotifications,
          child: _isLoading && _notifications.isEmpty
              ? Center(
                  child: CircularProgressIndicator(color: colors.copperGold),
                )
              : _error != null && _notifications.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.cloud_off_rounded,
                              color: FixoraColors.error,
                              size: 40,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: colors.textSecondary),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: _loadNotifications,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _notifications.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: 140),
                            Center(
                              child: Text(
                                'No notifications yet',
                                style: TextStyle(color: colors.textSecondary),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _notifications.length,
                          itemBuilder: (context, index) {
                            final item = _notifications[index];
                            return InkWell(
                              onTap: () => _onTapNotification(item),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  gradient: colors.cardGradient,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: item.isRead
                                        ? colors.border
                                        : colors.copperGold
                                            .withValues(alpha: 0.7),
                                    width: item.isRead ? 1.0 : 1.3,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: item.isRead
                                            ? FixoraColors.elevatedSurface
                                            : FixoraColors.accentSoftFill,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        item.eventType.contains('requested')
                                            ? Icons.build_circle_outlined
                                            : Icons.notifications_active_outlined,
                                        color: item.isRead
                                            ? colors.textSecondary
                                            : colors.copperGold,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item.title,
                                                  style: TextStyle(
                                                    color: colors.textPrimary,
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
                                              if (!item.isRead)
                                                Container(
                                                  width: 8,
                                                  height: 8,
                                                  decoration: BoxDecoration(
                                                    color: colors.copperGold,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            item.body,
                                            style: TextStyle(
                                              color: colors.textSecondary,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                          if (item.bookingReference != null) ...[
                                            const SizedBox(height: 6),
                                            Text(
                                              item.bookingReference!,
                                              style: TextStyle(
                                                color: colors.copperGold,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
        ),
      ),
    );
  }
}
