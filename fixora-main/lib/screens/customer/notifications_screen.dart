import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../services/realtime_sync_service.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import 'booking_details_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await Provider.of<AppState>(context, listen: false).refreshNotifications();
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Could not load notifications from server.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openNotification(
    FixoraNotificationItem item,
    AppState appState,
  ) async {
    if (!item.isRead) {
      await appState.markNotificationRead(item.id);
    }
    if (!mounted) return;
    if (item.bookingReference != null && item.bookingReference!.isNotEmpty) {
      await appState.fetchBackendBookings();
      if (!mounted) return;
      final matches = appState.bookings
          .where((b) => b.id == item.bookingReference)
          .toList();
      if (matches.isNotEmpty) {
        Navigator.of(context).push(
          SmoothPageRoute(page: BookingDetailsScreen(booking: matches.first)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Booking ${item.bookingReference} is not in active list.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final items = appState.notifications;
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: FixoraAppBar(
        title: 'Notifications',
        actions: [
          if (appState.unreadNotificationCount > 0)
            TextButton(
              onPressed: () => appState.markAllNotificationsRead(),
              child: Text(
                'Mark all',
                style: FixoraTypography.labelMedium.copyWith(
                  color: FixoraColors.primaryViolet,
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        color: FixoraColors.primaryViolet,
        onRefresh: _load,
        child: _isLoading && items.isEmpty
            ? ListView.separated(
                padding: EdgeInsets.all(horizontalPad),
                itemCount: 4,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: FixoraSpacing.sm),
                itemBuilder: (_, _) => const FixoraSkeletonBox(height: 84),
              )
            : _error != null && items.isEmpty
                ? FixoraErrorState(message: _error!, onRetry: _load)
                : items.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 120),
                          FixoraEmptyState(
                            icon: Icons.notifications_none_rounded,
                            title: 'No notifications yet',
                            message:
                                'Real-time booking confirmations, technician assignments, and status updates will appear here.',
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: EdgeInsets.all(horizontalPad),
                        itemCount: items.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: FixoraSpacing.sm),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return FixoraCard(
                            isGlass: !item.isRead,
                            borderColor: item.isRead
                                ? FixoraColors.border
                                : FixoraColors.primaryViolet
                                    .withValues(alpha: 0.45),
                            onTap: () => _openNotification(item, appState),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: item.isRead
                                        ? FixoraColors.elevatedSurface
                                        : FixoraColors.accentSoftFill,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    item.eventType.contains('accepted')
                                        ? Icons.check_circle_outline_rounded
                                        : (item.eventType.contains('cancelled')
                                            ? Icons.cancel_outlined
                                            : Icons.notifications_active_outlined),
                                    color: item.isRead
                                        ? FixoraColors.textMuted
                                        : FixoraColors.primaryViolet,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: FixoraSpacing.sm),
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
                                              style: FixoraTypography.titleMedium
                                                  .copyWith(fontSize: 14.5),
                                            ),
                                          ),
                                          if (!item.isRead)
                                            Container(
                                              width: 8,
                                              height: 8,
                                              decoration: const BoxDecoration(
                                                color: FixoraColors.primaryViolet,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.body,
                                        style: FixoraTypography.bodySmall,
                                      ),
                                      if (item.bookingReference != null) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          item.bookingReference!,
                                          style:
                                              FixoraTypography.caption.copyWith(
                                            color: FixoraColors.primaryViolet,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
