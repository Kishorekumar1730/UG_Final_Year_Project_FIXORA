import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../models/notification_model.dart';
import '../../services/job_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<NotificationModel> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    final list = await JobService.getNotifications();
    if (!mounted) return;
    setState(() {
      _notifications = list;
      _isLoading = false;
    });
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
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: colors.copperGold,
          backgroundColor: colors.cardBg,
          onRefresh: _loadNotifications,
          child: _notifications.isEmpty
              ? Center(
                  child: Text('No notifications yet',
                      style: TextStyle(color: colors.textSecondary)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _notifications.length,
                  itemBuilder: (context, index) {
                    final item = _notifications[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: colors.cardGradient,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: item.isRead
                              ? colors.border
                              : colors.copperGold.withOpacity(0.7),
                          width: item.isRead ? 1.0 : 1.3,
                        ),
                        boxShadow: !item.isRead
                            ? [
                                BoxShadow(
                                  color: colors.copperGold.withOpacity(0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: item.isRead
                                  ? colors.secondaryTeal
                                      .withOpacity(colors.isDark ? 0.25 : 0.12)
                                  : colors.copperGold.withOpacity(0.2),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: item.isRead
                                    ? colors.secondaryTeal
                                    : colors.copperGold,
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              Icons.notifications_active_outlined,
                              color: item.isRead
                                  ? colors.secondaryTeal
                                  : colors.copperGold,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: TextStyle(
                                            color: colors.textPrimary,
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    Text(
                                      item.timestamp,
                                      style: TextStyle(
                                          color: colors.textSecondary,
                                          fontSize: 10.5),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.message,
                                  style: TextStyle(
                                      color: colors.textSecondary,
                                      fontSize: 12.5,
                                      height: 1.3),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
