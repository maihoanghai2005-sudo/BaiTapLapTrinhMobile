import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

enum AppNotificationType {
  news,
  exam,
  attendanceSuccess,
  attendanceFailure,
  grade,
}

class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
    this.dedupeKey,
  });

  final String id;
  final AppNotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;
  final String? dedupeKey;

  AppNotificationItem copyWith({bool? isRead}) {
    return AppNotificationItem(
      id: id,
      type: type,
      title: title,
      body: body,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      dedupeKey: dedupeKey,
    );
  }
}

/// Quản lý trung tâm thông báo trong ứng dụng + thông báo hệ thống cục bộ (Android/iOS).
class AppNotificationService extends ChangeNotifier {
  AppNotificationService({
    this.enableSystemNotifications = true,
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final bool enableSystemNotifications;
  final FlutterLocalNotificationsPlugin _plugin;

  final List<AppNotificationItem> _items = [];
  final Set<String> _seenDedupeKeys = {};
  bool _initialized = false;
  int _nextLocalId = 1000;

  List<AppNotificationItem> get items => List.unmodifiable(_items);

  int get unreadCount => _items.where((e) => !e.isRead).length;

  Future<void> init() async {
    if (_initialized || !enableSystemNotifications) return;
    _initialized = true;

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings();
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );

      await _plugin.initialize(settings: settings);

      if (!kIsWeb && Platform.isAndroid) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.requestNotificationsPermission();
      }
    } catch (_) {
      // Bỏ qua lỗi plugin trên nền tảng không hỗ trợ (ví dụ unit test).
    }
  }

  /// Tạo thông báo mới trong app và đẩy thông báo hệ thống cục bộ.
  /// Trả về `true` nếu thông báo được thêm mới (không bị trùng dedupeKey).
  Future<bool> notify({
    required AppNotificationType type,
    required String title,
    required String body,
    String? dedupeKey,
    bool showSystemBanner = true,
  }) async {
    if (dedupeKey != null && !_seenDedupeKeys.add(dedupeKey)) {
      return false;
    }

    final item = AppNotificationItem(
      id: 'notif_${DateTime.now().microsecondsSinceEpoch}_${_nextLocalId++}',
      type: type,
      title: title,
      body: body,
      createdAt: DateTime.now(),
      dedupeKey: dedupeKey,
    );

    _items.insert(0, item);
    notifyListeners();

    if (showSystemBanner && enableSystemNotifications) {
      await _showSystemNotification(item);
    }
    return true;
  }

  Future<void> _showSystemNotification(AppNotificationItem item) async {
    try {
      if (!_initialized) {
        await init();
      }
      const androidDetails = AndroidNotificationDetails(
        'ehutech_alerts',
        'Thông báo E-Hutech',
        channelDescription:
            'Thông báo tin tức mới, lịch thi sắp tới, điểm danh QR và điểm thi.',
        importance: Importance.high,
        priority: Priority.high,
      );
      const darwinDetails = DarwinNotificationDetails();
      const details = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
      );

      await _plugin.show(
        id: _nextLocalId++,
        title: item.title,
        body: item.body,
        notificationDetails: details,
        payload: item.type.name,
      );
    } catch (_) {
      // Không làm crash ứng dụng nếu quyền thông báo bị từ chối.
    }
  }

  void markAsRead(String id) {
    final index = _items.indexWhere((e) => e.id == id);
    if (index == -1 || _items[index].isRead) return;
    _items[index] = _items[index].copyWith(isRead: true);
    notifyListeners();
  }

  void markAllAsRead() {
    var changed = false;
    for (var i = 0; i < _items.length; i++) {
      if (!_items[i].isRead) {
        _items[i] = _items[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void clearAll() {
    _items.clear();
    _seenDedupeKeys.clear();
    notifyListeners();
  }
}
