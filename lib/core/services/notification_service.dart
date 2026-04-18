import 'package:flutter/material.dart';

class NotificationService {
  Future<void> initialize() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }

  Future<void> requestPermission() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }

  Future<String?> getFCMToken() async {
    return 'mock-fcm-token';
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    debugPrint('Local notification: $title - $body - $payload');
  }

  Future<void> showLocalNotification({
    required String title,
    required String body,
  }) async {
    await _showLocalNotification(title: title, body: body);
  }
}
