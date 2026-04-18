import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WebSocketService {
  final _controller = StreamController<Map<String, dynamic>>.broadcast();
  WebSocketChannel? _channel;
  
  Stream<Map<String, dynamic>> get stream => _controller.stream;
  
  Future<void> connect(String orderId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    
    if (token == null) return;

    final wsUrl = Uri.parse('ws://192.168.1.5:8000/api/notification/ws?token=$token');
    
    try {
      _channel = WebSocketChannel.connect(wsUrl);
      _channel!.stream.listen(
        (message) {
          final data = jsonDecode(message);
          _controller.add(data);
        },
        onError: (e) {
          debugPrint('WebSocket Error: $e');
        },
        onDone: () {
          debugPrint('WebSocket Closed');
        },
      );
    } catch (e) {
      debugPrint('Failed to connect to WS: $e');
    }
  }

  void disconnect() {
    _channel?.sink.close();
    _channel = null;
  }
  
  void dispose() {
    disconnect();
    _controller.close();
  }
}
