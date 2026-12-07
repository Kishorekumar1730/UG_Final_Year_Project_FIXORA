import 'dart:async';
import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'api_service.dart';

@pragma('vm:entry-point')
Future<void> fixoraCustomerFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  debugPrint('[CustomerFCM] Background message: ${message.messageId}');
}

class FixoraNotificationItem {
  final int id;
  final String eventType;
  final String title;
  final String body;
  final int? bookingId;
  final String? bookingReference;
  final bool isRead;
  final DateTime createdAt;

  const FixoraNotificationItem({
    required this.id,
    required this.eventType,
    required this.title,
    required this.body,
    this.bookingId,
    this.bookingReference,
    required this.isRead,
    required this.createdAt,
  });

  factory FixoraNotificationItem.fromJson(Map<String, dynamic> json) {
    return FixoraNotificationItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      eventType: (json['event_type'] as String?) ?? 'notification.created',
      title: (json['title'] as String?) ?? 'FIXORA Update',
      body: (json['body'] as String?) ?? '',
      bookingId: (json['booking_id'] as num?)?.toInt(),
      bookingReference: json['booking_reference'] as String?,
      isRead: (json['is_read'] as bool?) ?? false,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Manages real-time WebSocket synchronization, FCM device tokens, and
/// persistent notification center REST calls for the FIXORA Customer App.
class RealtimeSyncService {
  static final RealtimeSyncService _instance = RealtimeSyncService._internal();
  factory RealtimeSyncService() => _instance;
  RealtimeSyncService._internal();

  WebSocketChannel? _channel;
  StreamSubscription? _wsSub;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  int _lastNotificationId = 0;
  bool _manuallyStopped = false;
  bool _firebaseInitialized = false;
  String? _registeredFcmToken;

  void Function(Map<String, dynamic> event)? onRealtimeEvent;
  void Function(String? bookingRef)? onNotificationTap;

  Future<void> initFirebaseIfAvailable() async {
    if (_firebaseInitialized) return;
    try {
      await Firebase.initializeApp();
      _firebaseInitialized = true;
      FirebaseMessaging.onBackgroundMessage(
        fixoraCustomerFirebaseBackgroundHandler,
      );

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);

      FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
        onRealtimeEvent?.call({
          'event_type': msg.data['event_type'] ?? 'notification.created',
          'booking_reference': msg.data['booking_reference'],
          'title': msg.notification?.title ?? 'FIXORA Update',
          'body': msg.notification?.body ?? '',
        });
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage msg) {
        onNotificationTap?.call(msg.data['booking_reference'] as String?);
      });

      final initialMsg = await messaging.getInitialMessage();
      if (initialMsg != null) {
        onNotificationTap?.call(
          initialMsg.data['booking_reference'] as String?,
        );
      }

      messaging.onTokenRefresh.listen((newToken) {
        _sendFcmTokenToBackend(newToken);
      });
    } catch (e) {
      debugPrint('[CustomerSync] Firebase init skipped/unavailable: $e');
    }
  }

  Future<void> registerCurrentFcmToken() async {
    if (!_firebaseInitialized) {
      await initFirebaseIfAvailable();
    }
    if (!_firebaseInitialized) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _sendFcmTokenToBackend(token);
      }
    } catch (e) {
      debugPrint('[CustomerSync] FCM token fetch note: $e');
    }
  }

  Future<void> _sendFcmTokenToBackend(String fcmToken) async {
    try {
      final jwt = await ApiService().getToken();
      if (jwt == null || jwt.isEmpty) return;
      final resp = await ApiService().post('/notifications/devices', {
        'device_token': fcmToken,
        'app_type': 'customer',
        'platform': kIsWeb ? 'web' : 'android',
      }).timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        _registeredFcmToken = fcmToken;
      }
    } catch (e) {
      debugPrint('[CustomerSync] FCM register note: $e');
    }
  }

  Future<void> unregisterFcmToken() async {
    final fcm = _registeredFcmToken;
    if (fcm == null || fcm.isEmpty) return;
    try {
      await ApiService().post('/notifications/devices', {
        'device_token': fcm,
        'app_type': 'customer',
        'platform': 'android',
      });
    } catch (_) {}
    _registeredFcmToken = null;
  }

  String _buildWsUrl(String jwt) {
    final httpBase = ApiService.baseUrl;
    final wsBase = httpBase.startsWith('https://')
        ? httpBase.replaceFirst('https://', 'wss://')
        : httpBase.replaceFirst('http://', 'ws://');
    return '$wsBase/ws?token=${Uri.encodeQueryComponent(jwt)}';
  }

  Future<void> connectWebSocket() async {
    _manuallyStopped = false;
    final jwt = await ApiService().getToken();
    if (jwt == null || jwt.isEmpty) return;

    _closeSocketOnly();
    try {
      final uri = Uri.parse(_buildWsUrl(jwt));
      _channel = WebSocketChannel.connect(uri);
      _reconnectAttempts = 0;

      _wsSub = _channel!.stream.listen(
        (raw) {
          try {
            final decoded = jsonDecode(raw.toString());
            if (decoded is Map<String, dynamic>) {
              final nid = (decoded['notification_id'] as num?)?.toInt();
              if (nid != null && nid > _lastNotificationId) {
                _lastNotificationId = nid;
              }
              if (decoded['event_type'] == 'connection.ready') {
                _channel?.sink.add(
                  jsonEncode({
                    'action': 'sync',
                    'last_notification_id': _lastNotificationId,
                  }),
                );
              } else if (decoded['event_type'] != 'pong') {
                onRealtimeEvent?.call(decoded);
              }
            }
          } catch (_) {}
        },
        onError: (_) => _scheduleReconnect(),
        onDone: () {
          if (!_manuallyStopped) _scheduleReconnect();
        },
      );

      _heartbeatTimer?.cancel();
      _heartbeatTimer = Timer.periodic(const Duration(seconds: 25), (_) {
        try {
          _channel?.sink.add('ping');
        } catch (_) {}
      });
    } catch (e) {
      debugPrint('[CustomerSync] WS connect note: $e');
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_manuallyStopped) return;
    _reconnectTimer?.cancel();
    _reconnectAttempts = (_reconnectAttempts + 1).clamp(1, 5);
    final delaySec = 2 * _reconnectAttempts;
    _reconnectTimer = Timer(Duration(seconds: delaySec), () {
      if (!_manuallyStopped) connectWebSocket();
    });
  }

  void _closeSocketOnly() {
    _heartbeatTimer?.cancel();
    _wsSub?.cancel();
    _channel?.sink.close();
    _channel = null;
  }

  void disconnect() {
    _manuallyStopped = true;
    _reconnectTimer?.cancel();
    _closeSocketOnly();
  }

  Future<({List<FixoraNotificationItem> items, int unreadCount})>
      fetchNotifications() async {
    final resp = await ApiService()
        .get('/notifications?limit=50')
        .timeout(const Duration(seconds: 6));
    if (resp.statusCode == 200) {
      final body = jsonDecode(resp.body);
      final data = body['data'] as Map<String, dynamic>? ?? {};
      final rawList = (data['notifications'] as List?) ?? [];
      final items = rawList
          .whereType<Map<String, dynamic>>()
          .map(FixoraNotificationItem.fromJson)
          .toList();
      if (items.isNotEmpty && items.first.id > _lastNotificationId) {
        _lastNotificationId = items.first.id;
      }
      return (
        items: items,
        unreadCount: (data['unread_count'] as num?)?.toInt() ?? 0,
      );
    }
    throw Exception('Failed to load notifications (${resp.statusCode})');
  }

  Future<void> markAsRead(int notificationId) async {
    await ApiService()
        .put('/notifications/$notificationId/read', {})
        .timeout(const Duration(seconds: 5));
  }

  Future<void> markAllAsRead() async {
    await ApiService()
        .put('/notifications/read-all', {})
        .timeout(const Duration(seconds: 5));
  }
}
