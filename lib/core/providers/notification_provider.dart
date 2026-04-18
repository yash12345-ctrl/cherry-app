import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime timestamp;
  final bool isRead;
  final String type; // 'order' or 'inventory'

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    this.isRead = false,
    this.type = 'order',
  });
}

final notificationProvider = StateNotifierProvider<NotificationNotifier, List<AppNotification>>((ref) {
  return NotificationNotifier();
});

class NotificationNotifier extends StateNotifier<List<AppNotification>> {
  NotificationNotifier()
      : super([
          AppNotification(
            id: 'welcome',
            title: 'Welcome to StockSmart',
            body: 'Your demo workspace is ready to explore.',
            timestamp: DateTime.now().subtract(const Duration(minutes: 12)),
            type: 'system',
          ),
          AppNotification(
            id: 'inventory',
            title: 'Low stock alert',
            body: 'Cooking Oil is running low.',
            timestamp: DateTime.now().subtract(const Duration(minutes: 4)),
            type: 'inventory',
          ),
        ]);
  
  void addNotification(AppNotification notification) {
    state = [notification, ...state];
  }
  
  void markAsRead(String id) {
    state = state.map((n) {
      if (n.id == id) {
        return AppNotification(
          id: n.id,
          title: n.title,
          body: n.body,
          timestamp: n.timestamp,
          isRead: true,
          type: n.type,
        );
      }
      return n;
    }).toList();
  }
  
  void clearAll() {
    state = [];
  }
  
  void dismiss(String id) {
    state = state.where((n) => n.id != id).toList();
  }
  
  int get unreadCount => state.where((n) => !n.isRead).length;
}
