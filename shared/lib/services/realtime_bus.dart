import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';

class RealtimeBus {
  final String url;
  WebSocketChannel? _channel;
  final _controller = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get stream => _controller.stream;

  RealtimeBus(this.url);

  Future<void> connect() async {
    if (_channel != null) return;
    _channel = WebSocketChannel.connect(Uri.parse(url));
    _channel!.stream.listen(
      (data) {
        try {
          final Map<String, dynamic> msg = json.decode(data as String);
          _controller.add(msg);
        } catch (_) {}
      },
      onDone: _reconnect,
      onError: (_) => _reconnect(),
    );
  }

  void _reconnect() {
    _channel = null;
    // Simple backoff
    Future.delayed(const Duration(seconds: 1), () {
      connect();
    });
  }

  void send(Map<String, dynamic> msg) {
    final c = _channel;
    if (c != null) {
      c.sink.add(json.encode(msg));
    }
  }

  Future<void> dispose() async {
    await _channel?.sink.close();
    await _controller.close();
  }
}
